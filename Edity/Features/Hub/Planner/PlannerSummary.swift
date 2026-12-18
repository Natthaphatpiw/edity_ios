import SwiftUI

/// The questions the month answers; each opens exactly the rows that add up to its number.
enum PlannerDrill: String, Identifiable {
    case paid, waiting, due, late, noDate
    var id: String { rawValue }
    func list(_ s: PlannerSums) -> [PlannerEntry] { switch self { case .paid: s.paid; case .waiting: s.waiting; case .due: s.due; case .late: s.late; case .noDate: s.noDate } }
    var isMoney: Bool { self == .paid || self == .waiting || self == .noDate }
    func title(_ month: String) -> String { switch self { case .paid: "ได้รับแล้วใน\(Day.monthName(month))"; case .waiting: "รอรับเงินของ\(Day.monthName(month))"; case .due: "งานที่ต้องส่งใน 7 วัน"; case .late: "เลยกำหนด"; case .noDate: "ใส่เงินไว้ แต่ยังไม่ลงวัน" } }
    var empty: String {
        switch self {
        case .paid: "เดือนนี้ยังไม่มีรายการที่ได้รับเงินแล้ว ใส่จำนวนเงินในงานจ้างหรือเพิ่มรายรับ แล้วเลือก “ได้รับแล้ว”"
        case .waiting: "ไม่มีเงินที่ค้างรับในเดือนนี้"
        case .due: "7 วันข้างหน้ายังไม่มีงานที่ต้องส่ง"
        case .late: "ไม่มีอะไรเลยกำหนด"
        case .noDate: "ไม่มีรายการแบบนี้แล้ว"
        }
    }
}

struct MonthMoney: View {
    let month: String
    let sums: PlannerSums
    let drill: (PlannerDrill) -> Void

    private var current: Bool { month == Day.month(Day.today) }
    private var name: String { String(Day.monthName(month).split(separator: " ").first ?? "") }

    var body: some View {
        Card(.sky) {
            Button { drill(.paid) } label: {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(current ? "รายรับเดือนนี้" : "รายรับ \(name)").font(.app(.small)).foregroundStyle(.n700)
                        Text(Fmt.baht(sums.paidTotal)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink)
                        Text(sums.paid.isEmpty ? "ยังไม่มีที่ได้รับ" : "ได้รับแล้ว \(sums.paid.count) รายการ").font(.app(.small)).foregroundStyle(.n700)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n700)
                }
                .contentShape(.rect)
            }
            .buttonStyle(RowPress())
            VStack(spacing: 0) {
                line("รอรับเงิน", sums.waiting.isEmpty ? "ไม่มีที่ค้างรับ" : "ยังไม่เข้า \(sums.waiting.count) รายการ", Fmt.baht(sums.waitingTotal), .waiting)
                line("งานที่ต้องส่งใน 7 วัน", "นับจากวันนี้", "\(sums.due.count) งาน", .due)
                line("เลยกำหนด", sums.late.isEmpty ? "ไม่มีอะไรค้าง" : "งานที่ยังไม่โพสต์ หรือเงินที่ยังไม่เข้า", "\(sums.late.count) รายการ", .late, bad: !sums.late.isEmpty)
            }
            if let b = sums.before { Text(compare(b.paid)).font(.app(.small)).foregroundStyle(.n700) }
            if !sums.noDate.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Text("มี \(sums.noDate.count) รายการที่ใส่เงินไว้ \(Fmt.baht(sums.noDateTotal)) แต่ยังไม่ลงวัน จึงยังไม่นับในเดือนไหน").font(.app(.small)).foregroundStyle(.n700)
                    TextLink("ดูรายการ") { drill(.noDate) }.padding(.vertical, 6)
                }
            }
        }
    }

    private func line(_ title: String, _ sub: String, _ value: String, _ d: PlannerDrill, bad: Bool = false) -> some View {
        VStack(spacing: 0) {
            Rectangle().fill(.sky2).frame(height: 1)
            Button { drill(d) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) { Text(title).font(.app(.body, .medium)).foregroundStyle(.ink); Text(sub).font(.app(.small)).foregroundStyle(.n700) }.multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                    Text(value).font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(bad ? .bad : .ink).fixedSize()
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n700)
                }
                .padding(.vertical, 10).frame(minHeight: 56).contentShape(.rect)
            }
            .buttonStyle(RowPress())
        }
    }

    private func compare(_ was: Double) -> String {
        let last = String(Day.monthName(Day.shift(month, -1)).split(separator: " ").first ?? ""), diff = sums.paidTotal - was
        return "\(last)ได้รับ \(Fmt.baht(was)) \(current ? "เดือนนี้ได้รับแล้ว" : "\(name)ได้รับ") \(Fmt.baht(sums.paidTotal))" + (diff == 0 ? "" : " \(diff > 0 ? "มากกว่า" : "น้อยกว่า") \(Fmt.baht(abs(diff)))") + (current ? " (เดือนนี้ยังไม่จบ)" : "")
    }
}

/// the rows behind one of the month's numbers
struct DrillSheet: View {
    let drill: PlannerDrill
    let month: String
    /// an order lives in its own room: this sheet goes away first
    let leave: (@escaping @MainActor () -> Void) -> Void
    @State private var store = PlannerStore.shared
    @State private var opened: PlannerItem?

    var body: some View {
        let list = drill.list(PlannerSums(store.loader.value ?? PlannerData(), month: month))
        NavigationStack {
            Screen(drill.title(month), closes: true) {
                if list.isEmpty { Card { EmptyNote(.calendar, drill.empty) } } else {
                    Text((drill.isMoney ? "รวม \(Fmt.baht(PlannerSums.total(list))) จาก " : "") + "\(list.count) รายการ").font(.app(.small)).monospacedDigit().foregroundStyle(.n700).padding(.leading, 6)
                    Card { Rows(list) { PlannerRow(entry: $0, showDate: true, explainsLate: drill == .late || drill == .due) } }
                }
            }
        }
        .onPlannerEntry { e in if let i = e.item { opened = i } else if let o = e.order { leave { Router.shared.go(.order(o.id)) } } }
        .sheet(item: $opened) { PlannerEditorSheet(id: $0.id, leave: leave) }
        .overlay(alignment: .top) { ToastView() }
    }
}
