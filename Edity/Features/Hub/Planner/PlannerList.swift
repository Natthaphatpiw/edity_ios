import SwiftUI

/// Everything in rows: this month or all of it, by date either way. Step and payment change right in the row.
struct PlannerList: View {
    let items: [PlannerItem]
    let orders: [PlannerOrder]
    let month: String
    @State private var all = false
    @State private var newestFirst = false

    private var rows: [PlannerEntry] {
        let e = (items.filter { all || $0.day == nil || Day.month($0.day!) == month }.map { PlannerEntry($0) } + orders.filter { all || Day.month($0.date) == month }.map { PlannerEntry($0) }).sorted(by: PlannerEntry.order)
        // rows with no day always sit at the end, whichever way the dates run
        let dated = e.filter { $0.date != nil }
        return (newestFirst ? dated.reversed() : dated) + e.filter { $0.date == nil }
    }

    var body: some View {
        let rows = rows
        VStack(alignment: .leading, spacing: 10) {
            Segmented([(false, Day.monthName(month)), (true, "ทุกเดือน")], value: $all)
            HStack {
                Text("\(rows.count) รายการ").font(.app(.small)).monospacedDigit().foregroundStyle(.n700)
                Spacer()
                Button { Haptic.pick(); withAnimation(.move) { newestFirst.toggle() } } label: {
                    HStack(spacing: 6) { Text("วันที่ " + (newestFirst ? "ใหม่ไปเก่า" : "เก่าไปใหม่")); Image(systemName: newestFirst ? "arrow.down" : "arrow.up").font(.system(size: 12, weight: .semibold)) }
                        .font(.app(.small, .medium)).foregroundStyle(.ink).frame(minHeight: Metrics.touch).contentShape(.rect)
                }
                .buttonStyle(Press())
            }
            .padding(.horizontal, 6)
            Card {
                if rows.isEmpty { Text("ยังไม่มีรายการใน\(all ? "แพลนเนอร์" : Day.monthName(month))").font(.app(.body)).foregroundStyle(.ink2).frame(maxWidth: .infinity).padding(.vertical, 24) }
                else { Rows(rows) { PlannerLine(entry: $0) } }
            }
        }
    }

}

/// one row: step and payment change in it, a swipe finishes or deletes it, three dots hold the rest
private struct PlannerLine: View {
    let entry: PlannerEntry
    @State private var choosing = false
    @Environment(\.openEntry) private var open

    var body: some View {
        let e = entry, temp = e.item?.isTemp == true
        VStack(alignment: .leading, spacing: 8) {
            Button { open(e) } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Beside(alignment: .firstTextBaseline, spacing: 12) {
                        Text(e.title).font(.app(.body, .medium)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                        if e.order != nil || e.hasMoney { Text(Fmt.baht(e.amount)).font(.app(.body, .semibold)).monospacedDigit().foregroundStyle(.ink).fixedSize() }
                    }
                    (Text([e.kind.label, e.brand].filter { !$0.isEmpty }.joined(separator: "  ") + "  ").foregroundStyle(.ink2) + Text(day(e)).foregroundStyle(e.lateText != nil ? .bad : .ink2)).font(.app(.small))
                }
                .multilineTextAlignment(.leading).contentShape(.rect)
            }
            .buttonStyle(RowPress())
            HStack(alignment: .top, spacing: 8) {
                Flow(spacing: 8) {
                    if let i = e.item, !temp {
                        if i.kind != .income { StepMenu(title: "สถานะของ “\(i.title)”", steps: Labels.plannerStatus, value: i.status.rawValue) { PlannerStore.shared.change(i.id, ["status": .string($0)]) } }
                        if i.hasMoney { StepMenu(title: "การรับเงินของ “\(i.title)”", steps: Self.pay, value: i.pay == .paid ? "paid" : "waiting", tone: i.pay == .paid ? .good : .ink) { PlannerStore.shared.change(i.id, ["pay": .string($0)]) } }
                        if !i.platforms.isEmpty { PlatformMarks(i.platforms, 17).frame(minHeight: Metrics.touch) }
                    } else if let o = e.order {
                        Tag(Labels.orderStatus[o.status], o.status == .completed ? .good : .plain)
                        Tag(Labels.payStatus[o.paid ? "paid" : "waiting"], o.paid ? .good : .plain)
                    } else if temp { Text("กำลังเพิ่ม").font(.app(.small)).foregroundStyle(.ink2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let i = e.item, !temp {
                    Menu { PlannerMenu(entry: e, i: i, choosing: $choosing) } label: { MoreDots() }.accessibilityLabel("ตัวเลือกของ \(e.title)").choosesDay($choosing, i)
                }
            }
        }
        .padding(.vertical, 14)
        .modifier(PlannerActions(entry: e))
        .swipes(swipes)
    }

    private var swipes: [SwipeAction] {
        guard let i = entry.item, !i.isTemp else { return [] }
        let store = PlannerStore.shared
        return (i.canFinish ? [SwipeAction("เสร็จแล้ว", "checkmark", .good) { store.finish(i) }] : []) + [SwipeAction("ลบ", "trash", .danger) { store.remove([i.id]) }]
    }

    private func day(_ e: PlannerEntry) -> String {
        guard let d = e.date else { return "ยังไม่ลงวัน" }
        return Fmt.thai(d) + (e.lateText != nil ? " เลย \(Day.between(d, Day.today)) วัน" : "")
    }
    private static let pay = LabelMap([("waiting", Labels.payStatus["waiting"]), ("paid", Labels.payStatus["paid"])])
}
