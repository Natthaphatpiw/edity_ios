import SwiftUI

/// What needs attention: everything already late, then the next 14 days, day by day.
struct PlannerUpcoming: View {
    let items: [PlannerItem]
    let orders: [PlannerOrder]

    var body: some View {
        let all = (items.map { PlannerEntry($0) } + orders.map { PlannerEntry($0) }).sorted(by: PlannerEntry.order)
        let late = all.filter(\.late), today = Day.today, end = Day.add(today, 13)
        let ahead = all.filter { e in
            guard let d = e.date, d >= today, d <= end else { return false }
            return e.item.map { !$0.isDone } ?? e.order?.isOpen ?? false
        }
        let days = Dictionary(grouping: ahead) { $0.date! }
        Card {
            CardHead("ที่จะถึง", sub: "ที่เลยกำหนดมาแล้ว และ 14 วันข้างหน้า")
            if late.isEmpty, days.isEmpty { Text("14 วันข้างหน้ายังไม่มีอะไรลงไว้ และไม่มีอะไรเลยกำหนด").font(.app(.body)).foregroundStyle(.ink2) }
            VStack(alignment: .leading, spacing: 14) {
                if !late.isEmpty {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) { Text("เลยกำหนด").font(.app(.body, .semibold)).foregroundStyle(.bad); Tag("\(late.count)", .alert) }
                        Rows(late) { PlannerRow(entry: $0, showDate: true, explainsLate: true) }
                    }
                }
                ForEach(days.keys.sorted(), id: \.self) { d in
                    VStack(alignment: .leading, spacing: 2) {
                        (Text(Day.heading(d)).font(.app(.body, .semibold)).foregroundStyle(.ink) + Text(d <= Day.add(today, 1) ? "  " + Fmt.thai(d) : "").font(.app(.small)).foregroundStyle(.ink2)).accessibilityAddTraits(.isHeader)
                        Rows(days[d] ?? []) { PlannerRow(entry: $0) }
                    }
                }
            }
        }
    }
}
