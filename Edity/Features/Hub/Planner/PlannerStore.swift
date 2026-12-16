import Observation
import SwiftUI

/// The planner's data, shared by every view of it. A change shows at once and is sent behind it;
/// when the server refuses, the change is taken back and a line says so.
@MainActor @Observable
final class PlannerStore {
    static let shared = PlannerStore()

    typealias Patch = [String: JSONValue]
    enum Saved { case ok(PlannerItem), failed(Error) }

    let loader: Loader<PlannerData>
    /// changes still on their way, per item: the server's copy is taken only when the last one lands
    @ObservationIgnored private var inFlight: [String: Int] = [:]
    @ObservationIgnored private var owner: String?

    private init() {
        loader = Loader { throw CancellationError() }
        loader.fetch = { [unowned self] in self.merged(try await API.get("/v1/hub/planner")) }
    }

    var items: [PlannerItem] { loader.value?.items ?? [] }
    var orders: [PlannerOrder] { loader.value?.orders ?? [] }
    func item(_ id: String) -> PlannerItem? { items.first { $0.id == id } }

    /// another account's planner must never flash up
    func claim() {
        let me = Session.shared.user?.id
        if owner != me { loader.reset(); inFlight = [:]; owner = me }
    }

    func load() async { claim(); await loader.load() }

    /// an answer that left the server before a change of ours keeps that change
    private func merged(_ fresh: PlannerData) -> PlannerData {
        guard let now = loader.value else { remind(fresh.items); return fresh }
        var d = fresh
        d.items = fresh.items.map { f in inFlight[f.id] == nil ? f : now.items.first { $0.id == f.id } ?? f } + now.items.filter(\.isTemp)
        remind(d.items)
        return d
    }

    private func mutate(_ change: (inout [PlannerItem]) -> Void) {
        guard var d = loader.value else { return }
        change(&d.items)
        withAnimation(.move) { loader.set(d) }
        remind(d.items)
    }
    private func put(_ item: PlannerItem, for id: String) { mutate { l in if let i = l.firstIndex(where: { $0.id == id }) { l[i] = item } } }
    private func remind(_ items: [PlannerItem]) { PlannerReminders.shared.sync(items) }

    private struct Answer: Decodable { let item: PlannerItem }

    @discardableResult
    func create(_ draft: Patch, quiet: Bool = false) async -> Saved {
        var base = PlannerItem()
        base.id = "tmp_" + UUID().uuidString
        base.kind = draft["kind"]?.string.map { PlannerKind(rawValue: $0) } ?? .content
        base.status = base.kind == .income ? .posted : .idea
        base.pay = .none
        base.createdAt = ISO8601DateFormatter().string(from: .now)
        base.updatedAt = base.createdAt
        mutate { $0.append(base.with(draft)) }
        do {
            let a: Answer = try await API.send("POST", "/v1/hub/planner/items", JSONValue.object(draft))
            put(a.item, for: base.id)
            return .ok(a.item)
        } catch {
            mutate { $0.removeAll { $0.id == base.id } }
            if !quiet { say("เพิ่ม “\(draft["title"]?.string ?? "")” ไม่สำเร็จ จึงเอาออกจากรายการแล้ว", error) }
            return .failed(error)
        }
    }

    @discardableResult
    func patch(_ id: String, _ changes: Patch, quiet: Bool = false) async -> Saved {
        guard let was = item(id) else { return .failed(APIError(status: 404, message: "ไม่พบรายการนี้แล้ว")) }
        put(was.with(changes), for: id)
        inFlight[id, default: 0] += 1
        func landed() -> Bool { let n = (inFlight[id] ?? 1) - 1; inFlight[id] = n > 0 ? n : nil; return n <= 0 }
        do {
            let a: Answer = try await API.send("PATCH", "/v1/hub/planner/items/\(id)", JSONValue.object(changes))
            if landed() { put(a.item, for: id) }
            return .ok(a.item)
        } catch {
            _ = landed()
            // only the fields this change touched go back, and pay, which the money rules may have moved
            if let now = item(id), let old = JSONValue(encoding: was)?.object {
                var undo: Patch = [:]
                for k in Array(changes.keys) + ["pay"] { undo[k] = old[k] ?? .null }
                put(now.with(undo, settling: false), for: id)
            }
            if !quiet { say("บันทึก “\(was.title)” ไม่สำเร็จ จึงคืนค่าเดิมให้แล้ว", error) }
            return .failed(error)
        }
    }

    func change(_ id: String, _ changes: Patch) { Haptic.tap(); Task { await patch(id, changes) } }

    func remove(_ id: String) async {
        guard let was = item(id) else { return }
        mutate { $0.removeAll { $0.id == id } }
        do { try await API.tell("DELETE", "/v1/hub/planner/items/\(id)") } catch {
            mutate { l in if !l.contains(where: { $0.id == id }) { l.append(was) } }
            say("ลบ “\(was.title)” ไม่สำเร็จ จึงใส่กลับให้แล้ว", error)
        }
    }

    /// a new day for an item, or nil to take its day away
    func move(_ id: String, to day: String?) {
        guard let i = item(id), !i.isTemp, i.day != day else { return }
        change(id, day.map { ["date": .string($0)] } ?? ["date": .null, "time": .null])
    }

    private func say(_ text: String, _ error: Error) { Toast.show(error.thai.map { "\(text) (\($0))" } ?? text, .bad) }
}

extension PlannerItem {
    /// still being created on the server: shown, not yet editable
    var isTemp: Bool { id.hasPrefix("tmp_") }
    var day: String? { date.flatMap { $0.isEmpty ? nil : $0 } }

    /// the item as the server will store it after a change; it applies the same two money rules
    func with(_ changes: PlannerStore.Patch, settling: Bool = true) -> PlannerItem {
        guard var o = JSONValue(encoding: self)?.object else { return self }
        for (k, v) in changes { o[k] = v == .null ? nil : v }
        guard var out: PlannerItem = JSONValue.object(o).decoded() else { return self }
        if settling {
            if out.amount > 0, out.pay == .none { out.pay = .waiting }
            if out.amount == 0, out.kind != .income { out.pay = .none }
        }
        return out
    }
}
