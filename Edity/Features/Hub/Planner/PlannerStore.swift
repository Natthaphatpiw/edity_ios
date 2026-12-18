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
    /// taken off the list: while "เลิกทำ" can still bring them back, and for good after that.
    /// An answer that left the server before must not show them again.
    @ObservationIgnored private var hidden: [String: PlannerItem] = [:]
    @ObservationIgnored private var gone: Set<String> = []
    @ObservationIgnored private var owner: String?

    private init() {
        loader = Loader { throw CancellationError() }
        loader.fetch = { [unowned self] in self.merged(try await Self.read()) }
    }

    /// the calendar and the sums need every order, so the pages after the first are read too
    static func read() async throws -> PlannerData {
        var d: PlannerData = try await API.get("/v1/hub/planner")
        if d.ordersPage?.nextCursor != nil { d.orders = try await everyRow("/v1/hub/planner/orders", first: Paged(d.orders, d.ordersPage)) }
        return d
    }

    var items: [PlannerItem] { loader.value?.items ?? [] }
    var orders: [PlannerOrder] { loader.value?.orders ?? [] }
    func item(_ id: String) -> PlannerItem? { items.first { $0.id == id } }

    /// another account's planner must never flash up
    func claim() {
        let me = Session.shared.user?.id
        if owner != me { loader.reset(); inFlight = [:]; hidden = [:]; gone = []; owner = me }
    }

    func load() async { claim(); await loader.load() }

    /// an answer that left the server before a change of ours keeps that change
    private func merged(_ fresh: PlannerData) -> PlannerData {
        var d = fresh
        d.items = fresh.items.filter { hidden[$0.id] == nil && !gone.contains($0.id) }
        guard let now = loader.value else { remind(d.items); return d }
        d.items = d.items.map { f in inFlight[f.id] == nil ? f : now.items.first { $0.id == f.id } ?? f } + now.items.filter(\.isTemp)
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
    /// one that can still come back keeps its reminder
    private func remind(_ items: [PlannerItem]) { PlannerReminders.shared.sync(items + hidden.values) }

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

    func finish(_ i: PlannerItem) { change(i.id, ["status": .string(PlannerStatus.posted.rawValue)]) }

    /// they leave the list at once; the server hears of it when "เลิกทำ" is over
    func remove(_ ids: [String], _ said: String? = nil) {
        let was = items.filter { ids.contains($0.id) && !$0.isTemp }
        guard let first = was.first else { return }
        Undo.shared.offer(said ?? "ลบ “\(first.title)” แล้ว") { [self] in putBack(was) } send: { [self] in
            for i in was {
                do {
                    try await API.tell("DELETE", "/v1/hub/planner/items/\(i.id)")
                    gone.insert(i.id); hidden[i.id] = nil
                } catch {
                    putBack([i])
                    say("ลบ “\(i.title)” ไม่สำเร็จ จึงใส่กลับให้แล้ว", error)
                }
            }
            remind(items)
        }
        for i in was { hidden[i.id] = i }
        mutate { l in l.removeAll { hidden[$0.id] != nil } }
    }
    private func putBack(_ was: [PlannerItem]) {
        for i in was { hidden[i.id] = nil }
        mutate { l in l += was.filter { i in !l.contains { $0.id == i.id } } }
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
