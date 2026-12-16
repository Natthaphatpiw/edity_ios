import SwiftUI

/// One row of the planner: the creator's own item, or an order on Edity.
struct PlannerEntry: Identifiable, Hashable {
    enum Kind: String, CaseIterable, Identifiable {
        case content, job, order, income
        var id: String { rawValue }
        var label: String { self == .order ? "ออเดอร์ Edity" : Labels.plannerKind[rawValue] }
        var icon: DuoIcon { switch self { case .content: .video; case .job: .briefcase; case .order: .shield; case .income: .coin } }
        var dot: Color { switch self { case .content: .n400; case .job: .skyDeep; case .order: .ink; case .income: .good } }
    }

    var item: PlannerItem?
    var order: PlannerOrder?
    init(_ item: PlannerItem) { self.item = item }
    init(_ order: PlannerOrder) { self.order = order }

    static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.item?.updatedAt == b.item?.updatedAt && a.order?.status == b.order?.status }
    func hash(into h: inout Hasher) { h.combine(id) }

    var id: String { item?.id ?? "o:" + (order?.id ?? "") }
    var title: String { item?.title ?? order?.title ?? "" }
    var brand: String { item?.brand ?? order?.brand ?? "" }
    var date: String? { item?.date.flatMap { $0.isEmpty ? nil : $0 } ?? order?.date }
    var amount: Double { item?.amount ?? order?.net ?? 0 }
    var paid: Bool { item.map { $0.pay == .paid } ?? order?.paid ?? false }
    var kind: Kind { order != nil ? .order : Kind(rawValue: item?.kind.rawValue ?? "") ?? .content }
    var hasMoney: Bool { item?.hasMoney ?? ((order?.net ?? 0) > 0) }
    var late: Bool { item?.isLate ?? order?.isLate ?? false }
    var done: Bool { item?.isDone ?? (order?.status == .completed) }

    /// where it stands, in words and a tone
    var state: (label: String, tone: Color) {
        let today = Day.today
        if let o = order { return (Labels.orderStatus[o.status], o.status == .completed ? .good : o.isLate ? .bad : .ink) }
        guard let i = item else { return ("", .ink) }
        if i.kind == .income { return i.pay == .paid ? (Labels.payStatus["paid"], .good) : (Labels.payStatus["waiting"], i.payLate(today) ? .bad : .ink2) }
        if i.workLate(today) { return ("\(Labels.plannerStatus[i.status]) เลยกำหนด", .bad) }
        return (Labels.plannerStatus[i.status], i.status == .posted ? .good : i.status == .idea ? .ink2 : .ink)
    }

    /// how late, in the words the creator needs: the work, the money, or both
    var lateText: String? {
        let today = Day.today
        guard let d = date, d < today else { return nil }
        let n = Day.between(d, today)
        if let o = order { return o.isLate ? "เลยกำหนดส่ง \(n) วัน" : nil }
        guard let i = item else { return nil }
        if i.workLate(today) { return "เลยวันที่ตั้งไว้ \(n) วัน ยังไม่ได้โพสต์" + (i.payLate(today) ? "และยังไม่ได้รับเงิน" : "") }
        return i.payLate(today) ? "เลยวันที่ตั้งไว้ \(n) วัน ยังไม่ได้รับเงิน" : nil
    }

    /// by day, then time, own items before orders; no day comes last
    static func order(_ a: Self, _ b: Self) -> Bool {
        let x = (a.date ?? "9", a.item != nil ? 0 : 1, a.item?.time ?? "99", a.item?.createdAt ?? ""), y = (b.date ?? "9", b.item != nil ? 0 : 1, b.item?.time ?? "99", b.item?.createdAt ?? "")
        return x < y
    }
}

extension PlannerItem {
    /// money counts for hired work and income only; a clip of your own never carries an amount
    var hasMoney: Bool { kind != .content && amount > 0 && pay != .none }
    func workLate(_ today: String) -> Bool { kind != .income && !(date ?? "").isEmpty && date! < today && status != .posted }
    func payLate(_ today: String) -> Bool { hasMoney && pay == .waiting && !(date ?? "").isEmpty && date! < today }
    var isLate: Bool { let t = Day.today; return workLate(t) || payLate(t) }
    var isDone: Bool { (kind == .income || status == .posted) && pay != .waiting }
}

extension PlannerOrder {
    /// the next move is the creator's
    var isMine: Bool { [.inProgress, .revisionRequested, .draftApproved].contains(status) }
    var isOpen: Bool { isMine || status == .draftSubmitted }
    var isLate: Bool { isMine && date < Day.today }
}

/// What a month's planner adds up to. The "ฉัน" tab, the planner and finance read the same sums, so they never disagree.
struct PlannerSums {
    var paid: [PlannerEntry] = [], waiting: [PlannerEntry] = [], due: [PlannerEntry] = [], late: [PlannerEntry] = [], noDate: [PlannerEntry] = []
    /// last month's received and waiting; nil when it holds nothing
    var before: (paid: Double, waiting: Double)?

    static func total(_ l: [PlannerEntry]) -> Double { l.reduce(0) { $0 + $1.amount } }
    var paidTotal: Double { Self.total(paid) }
    var waitingTotal: Double { Self.total(waiting) }
    var noDateTotal: Double { Self.total(noDate) }

    init(_ data: PlannerData, month: String) {
        let today = Day.today, soon = Day.add(today, 7)
        let all = (data.items.map { PlannerEntry($0) } + data.orders.map { PlannerEntry($0) }).sorted(by: PlannerEntry.order)
        func money(_ m: String) -> [PlannerEntry] { all.filter { $0.hasMoney && $0.date.map(Day.month) == m } }
        let now = money(month), last = money(Day.shift(month, -1))
        paid = now.filter(\.paid)
        waiting = now.filter { !$0.paid }
        due = all.filter { e in
            guard let d = e.date, d >= today, d <= soon else { return false }
            return e.item.map { $0.kind != .income && $0.status != .posted } ?? e.order?.isOpen ?? false
        }
        late = all.filter(\.late)
        noDate = all.filter { $0.item?.hasMoney == true && $0.date == nil }
        if !last.isEmpty { before = (Self.total(last.filter(\.paid)), Self.total(last.filter { !$0.paid })) }
    }
}
