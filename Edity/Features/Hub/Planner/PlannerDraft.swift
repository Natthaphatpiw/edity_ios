import Observation
import SwiftUI

/// A form's own copy of an item. An existing item saves itself as it is changed; a new one is sent by its button.
@MainActor @Observable
final class PlannerDraft {
    struct Fields: Equatable {
        var kind = PlannerKind.content
        var title = ""
        var status = PlannerStatus.idea
        var date: String?
        var time: String?
        var platforms: [SocialPlatform] = []
        var brand = ""
        var dealType: DealType?
        var amount = 0.0
        var pay = PayStatus.none
        var notes = ""
        var checklist: [PlannerCheck] = []
        var draftUrl = ""
        var postUrl = ""
        var views = 0.0
        var gmv = 0.0
        var crmStage = CrmStage.lead
        var clientContact = ""
    }
    enum Key: String, CaseIterable { case kind, title, status, date, time, platforms, brand, dealType, amount, pay, notes, checklist, draftUrl, postUrl, views, gmv, crmStage, clientContact }
    enum Saving: Equatable { case idle, busy, saved, failed(String) }

    private(set) var f = Fields()
    private(set) var saving = Saving.idle
    /// nil while the item is new
    let id: String?
    var template: String?

    @ObservationIgnored private var dirty: Set<Key> = []
    @ObservationIgnored private var failedKeys: Set<Key> = []
    @ObservationIgnored private var timer: Task<Void, Never>?
    @ObservationIgnored private var running = false
    @ObservationIgnored private var closed = false

    init(_ i: PlannerItem) {
        id = i.id
        f = Fields(kind: i.kind, title: i.title, status: i.status, date: i.day, time: i.time.flatMap { $0.isEmpty ? nil : $0 }, platforms: i.platforms, brand: i.brand, dealType: i.dealType, amount: i.amount, pay: i.pay, notes: i.notes, checklist: i.checklist,
                   draftUrl: i.draftUrl ?? "", postUrl: i.postUrl ?? "", views: i.views ?? 0, gmv: i.gmv ?? 0, crmStage: i.kind == .job ? i.stage : .lead, clientContact: i.clientContact ?? "")
    }

    init(new kind: PlannerKind, date: String? = nil, title: String = "") {
        id = nil
        f.kind = kind
        f.title = title
        f.status = kind == .income ? .posted : .idea
        f.date = date ?? (kind == .income ? Day.today : nil)
        f.pay = kind == .income ? .paid : .none
    }

    var work: Bool { f.kind != .income }
    var money: Bool { f.kind != .content }
    /// something typed here would be lost
    var typed: Bool { id == nil && (!f.title.trimmedText.isEmpty || !f.notes.trimmedText.isEmpty || !f.brand.trimmedText.isEmpty || f.amount > 0 || !f.checklist.isEmpty) }
    var daysLate: Int { f.date.map { $0 < Day.today ? Day.between($0, Day.today) : 0 } ?? 0 }

    /// a binding that saves: choices at once, typing after a pause
    func bind<T>(_ path: WritableKeyPath<Fields, T>, _ key: Key, now: Bool = false) -> Binding<T> { Binding { self.f[keyPath: path] } set: { self.set(path, key, $0, now: now) } }

    func set<T>(_ path: WritableKeyPath<Fields, T>, _ key: Key, _ value: T, now: Bool = false) {
        let was = f
        f[keyPath: path] = value
        if id == nil, key == .kind, f.kind != was.kind {
            // moving to or from income: start from that kind's usual state
            if f.kind == .income { f.status = .posted; f.date = f.date ?? Day.today; if f.pay == .none { f.pay = .paid } } else if was.kind == .income { f.status = .idea }
        }
        // the same two money rules the server applies, so the form never shows a state it will not keep
        if f.date == nil { f.time = nil }
        if f.amount > 0, f.pay == .none { f.pay = .waiting }
        if f.amount == 0, f.kind != .income, f.pay != .none { f.pay = .none }
        guard id != nil, f != was else { return }
        dirty.insert(key)
        if key == .date, f.date == nil { dirty.insert(.time) }
        // the server drops the money of a clip of one's own: send it again when the item earns after all
        if key == .kind, was.kind == .content { dirty.formUnion([.amount, .pay]) }
        timer?.cancel()
        if now { flush() } else { timer = Task { try? await Task.sleep(for: .milliseconds(700)); if !Task.isCancelled { self.flush() } } }
    }

    /// sends what is waiting
    func flush() {
        timer?.cancel()
        // one at a time: two answers in the wrong order would leave the older text on the server
        guard let id, !dirty.isEmpty, !running else { return }
        let keys = dirty
        dirty = []
        let body = patch(keys)
        guard !body.isEmpty else { return }
        running = true
        saving = .busy
        Task {
            let r = await PlannerStore.shared.patch(id, body, quiet: true)
            running = false
            switch r {
            case .ok(let item):
                failedKeys.subtract(keys)
                // posted or paid with no day given: the server puts it on the day it happened
                if f.date == nil, !dirty.contains(.date), !keys.contains(.date), let d = item.day { f.date = d }
                saving = failedKeys.isEmpty ? .saved : .failed("ยังมีบางช่องที่ไม่ได้บันทึก")
            case .failed(let e):
                failedKeys.formUnion(keys)
                saving = .failed(e.thai ?? "บันทึกไม่สำเร็จ ลองอีกครั้ง")
                if closed { Toast.show("บันทึก “\(f.title.trimmedText)” ไม่สำเร็จ จึงคืนค่าเดิมให้แล้ว" + (e.thai.map { " (\($0))" } ?? ""), .bad); return }
            }
            flush()
        }
    }

    func open() { closed = false }
    /// nobody is looking at the form any more, so a failure is told by a toast
    func close() { closed = true; dirty.formUnion(failedKeys); failedKeys = []; flush() }

    func retry() { dirty.formUnion(failedKeys); failedKeys = []; flush() }
    func forget() { timer?.cancel(); dirty = [] }
    /// the script was saved beside this form and moved an idea one step on
    func took(_ status: PlannerStatus) { f.status = status }

    // MARK: what the server gets

    private func value(_ k: Key) -> JSONValue? {
        func text(_ s: String?) -> JSONValue { s.map { .string($0) } ?? .null }
        func link(_ s: String) -> JSONValue? { switch Self.link(s) { case .empty: .null; case .good(let u): .string(u); case .bad: nil } }
        switch k {
        case .kind: return .string(f.kind.rawValue)
        case .title: return f.title.trimmedText.isEmpty ? nil : .string(f.title.trimmedText)
        case .status: return .string(f.status.rawValue)
        case .date: return text(f.date)
        case .time: return text(f.time)
        case .platforms: return .list(f.platforms.map { .string($0.rawValue) })
        case .brand: return .string(f.brand.trimmedText)
        case .dealType: return text(f.dealType?.rawValue)
        case .amount: return .number(f.amount)
        case .pay: return .string(f.pay.rawValue)
        case .notes: return .string(f.notes)
        case .checklist: return .list(f.checklist.filter { !$0.text.trimmedText.isEmpty }.map { ["id": .string($0.id), "text": .string($0.text.trimmedText), "done": .bool($0.done)] })
        case .draftUrl: return link(f.draftUrl)
        case .postUrl: return link(f.postUrl)
        case .views: return f.views > 0 ? .number(f.views) : .null
        case .gmv: return f.gmv > 0 ? .number(f.gmv) : .null
        case .crmStage: return f.kind == .job ? .string(f.crmStage.rawValue) : .null
        case .clientContact: return .string(f.clientContact.trimmedText)
        }
    }
    private func patch(_ keys: Set<Key>) -> PlannerStore.Patch { Dictionary(uniqueKeysWithValues: keys.compactMap { k in value(k).map { (k.rawValue, $0) } }) }

    /// a new item: only what was filled in is sent
    func newItem() throws -> PlannerStore.Patch {
        if f.title.trimmedText.isEmpty { throw APIError(status: 400, message: "ใส่ชื่อก่อน จึงจะเพิ่มได้") }
        if Self.link(f.draftUrl) == .bad || Self.link(f.postUrl) == .bad { throw APIError(status: 400, message: "มีลิงก์ที่ยังไม่ถูก แก้หรือลบออกก่อน") }
        return patch(Set(Key.allCases)).filter { _, v in v != .null && v != .string("") && v != .list([]) }
    }

    enum Link: Equatable { case empty, good(String), bad }
    /// a link without its scheme gets https://
    static func link(_ s: String) -> Link {
        let t = s.trimmedText
        if t.isEmpty { return .empty }
        let u = t.lowercased().hasPrefix("http://") || t.lowercased().hasPrefix("https://") ? t : "https://" + t
        guard let host = URL(string: u)?.host(), host.contains("."), !host.hasSuffix(".") else { return .bad }
        return .good(u)
    }

    // MARK: ready-made checklists

    struct Template: Identifiable { let id: String; let label: String; let steps: [String] }
    static let templates = [
        Template(id: "review", label: "รีวิวสินค้า", steps: ["รับของ", "ลองใช้", "เขียนสคริปต์", "ถ่าย", "ตัดต่อ", "ส่งร่าง", "โพสต์และแนบลิงก์"]),
        Template(id: "affiliate", label: "คลิป affiliate ปักตะกร้า", steps: ["เลือกสินค้าและขอลิงก์ปักตะกร้า", "ลองใช้จริง จดจุดที่อยากบอกต่อ", "เขียนสคริปต์ 3 วินาทีแรก", "ถ่าย", "ตัดต่อ ใส่ราคาและโปรโมชัน", "โพสต์พร้อมปักตะกร้า", "ดูยอดคลิกและค่าคอมมิชชันหลัง 7 วัน"]),
        Template(id: "live", label: "ไลฟ์ขายของ", steps: ["นัดวันเวลา แจ้งผู้ติดตามล่วงหน้า", "เตรียมสินค้าและเช็กสต็อก", "ตั้งราคาและโค้ดส่วนลดในไลฟ์", "จัดมุมไลฟ์ ไฟ และไมค์", "ซ้อมลำดับการขาย", "ไลฟ์", "สรุปยอดและตอบคอมเมนต์ที่ค้าง"]),
    ]

    /// fills the checklist; steps typed by hand stay, after the template's. Picking it again takes them away
    func pick(_ t: Template) {
        let off = template == t.id
        template = off ? nil : t.id
        let own = f.checklist.filter { !$0.id.hasPrefix("t_") }
        f.checklist = (off ? [] : t.steps.enumerated().map { PlannerCheck(id: "t_\(t.id)_\($0.offset)", text: $0.element, done: false) }) + own
        if !off, f.title.trimmedText.isEmpty { f.title = t.label }
    }
}

extension String { var trimmedText: String { trimmingCharacters(in: .whitespacesAndNewlines) } }
