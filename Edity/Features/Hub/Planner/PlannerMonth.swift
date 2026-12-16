import SwiftUI

/// Which month everything below is about, and the way to another one.
struct MonthBar: View {
    @Binding var month: String
    var body: some View {
        HStack(spacing: 8) {
            Text(Day.monthName(month)).font(.app(.title, .semibold)).foregroundStyle(.ink).lineLimit(1).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader).contentTransition(.numericText())
            Spacer(minLength: 4)
            if month != Day.month(Day.today) { Button("วันนี้") { withAnimation(.move) { month = Day.month(Day.today) } }.buttonStyle(.lineSmall) }
            step("chevron.left", "เดือนก่อนหน้า", -1)
            step("chevron.right", "เดือนถัดไป", 1)
        }
        .padding(.leading, 4)
    }
    private func step(_ symbol: String, _ label: String, _ n: Int) -> some View {
        Button { Haptic.pick(); withAnimation(.move) { month = Day.shift(month, n) } } label: { Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(.ink).frame(width: 44, height: 44).background(.white, in: .circle).lift() }
            .buttonStyle(Press()).accessibilityLabel(label)
    }
}

/// The month small, a dot for each entry. A press picks the day, something dropped on a day moves there.
struct MonthGrid: View {
    @Binding var month: String
    @Binding var day: String
    let entries: [String: [PlannerEntry]]
    @State private var over: String?

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) { ForEach(Day.weekdays, id: \.self) { Text($0).font(.app(.small)).foregroundStyle(.n700).frame(maxWidth: .infinity) } }.accessibilityHidden(true).padding(.bottom, 2)
            ForEach(Day.grid(month), id: \.first) { week in HStack(spacing: 4) { ForEach(week, id: \.self) { cell($0) } } }
        }
        .contentShape(.rect)
        .simultaneousGesture(DragGesture(minimumDistance: 36, coordinateSpace: .global).onEnded { g in
            // a swipe from the edge goes back
            guard g.startLocation.x > 40, abs(g.translation.width) > 70, abs(g.translation.width) > abs(g.translation.height) * 2 else { return }
            Haptic.pick(); withAnimation(.move) { month = Day.shift(month, g.translation.width < 0 ? 1 : -1) }
        })
    }

    private func cell(_ d: String) -> some View {
        let list = entries[d] ?? [], on = d == day, today = d == Day.today, inside = Day.month(d) == month
        return Button { Haptic.pick(); withAnimation(.move) { day = d } } label: {
            VStack(spacing: 5) {
                Text("\(Int(d.suffix(2)) ?? 0)").font(.app(.lead, on || today ? .semibold : .regular)).monospacedDigit().foregroundStyle(on ? .white : inside ? .ink : .muted).lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 3) { ForEach(list.prefix(3)) { e in Circle().fill(e.late ? .alert : on && e.kind == .order ? .white : on && e.kind == .job ? .sky : e.kind.dot).frame(width: 6, height: 6) } }.frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 50).padding(.vertical, 1)
            .background { let shape = RoundedRectangle(cornerRadius: 14, style: .continuous); if on { shape.fill(.ink) } else if over == d { shape.fill(.sky2) } else if today { shape.fill(.white).lift() } }
            .contentShape(.rect)
        }
        .buttonStyle(Press())
        .dropDestination(for: String.self) { ids, _ in ids.first.map { PlannerStore.shared.move($0, to: d) }; return true } isTargeted: { over = $0 ? d : over == d ? nil : over }
        .accessibilityLabel("\(Day.long(d))\(today ? " วันนี้" : "") \(list.isEmpty ? "ไม่มีรายการ" : "\(list.count) รายการ")")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// what the dots stand for
struct MonthKey: View {
    var body: some View {
        Flow(spacing: 8) {
            ForEach(PlannerEntry.Kind.allCases) { dot($0.label, $0.dot) }
            dot("เลยกำหนด", .alert)
        }
        .padding(.leading, 4).accessibilityHidden(true)
    }
    private func dot(_ name: String, _ c: Color) -> some View { HStack(spacing: 6) { Circle().fill(c).frame(width: 8, height: 8); Text(name).font(.app(.small)).foregroundStyle(.n700) }.padding(.trailing, 6) }
}

/// the picked day's list under the month
struct DayCard: View {
    let day: String
    let entries: [PlannerEntry]
    let add: () -> Void
    var body: some View {
        Card {
            HStack(spacing: 12) {
                CardHead(Day.long(day), sub: day == Day.today ? "วันนี้" : nil)
                Button("เพิ่ม", systemImage: "plus", action: add).buttonStyle(.lineSmall).accessibilityLabel("เพิ่มรายการ\(Day.long(day))")
            }
            if entries.isEmpty { Text("ยังไม่มีรายการ").font(.app(.body)).foregroundStyle(.ink2) } else { Rows(entries) { PlannerRow(entry: $0) } }
        }
    }
}

/// items without a day: wait here until they are dropped on one, or opened and given one
struct NoDayCard: View {
    let items: [PlannerItem]
    @Environment(\.openEntry) private var open
    @State private var over = false
    var body: some View {
        Card {
            CardHead("ยังไม่ลงวัน", sub: items.isEmpty ? "ไอเดียที่ยังไม่รู้ว่าจะทำวันไหน จะมารออยู่ตรงนี้" : "กดค้างแล้วลากไปวางในวันที่ต้องการ หรือเปิดแล้วใส่วันที่")
            if !items.isEmpty {
                Flow(spacing: 8) {
                    ForEach(items) { i in
                        Button { open(PlannerEntry(i)) } label: {
                            HStack(spacing: 8) {
                                Duo(PlannerEntry(i).kind.icon, 18)
                                Text(i.title).font(.app(.small, .medium)).foregroundStyle(.ink).lineLimit(1)
                                Text(i.isTemp ? "กำลังเพิ่ม" : PlannerEntry(i).state.label).font(.app(.small)).foregroundStyle(.ink2).fixedSize()
                            }
                            .padding(.horizontal, 14).frame(minHeight: Metrics.touch).background(.n100, in: .capsule)
                        }
                        .buttonStyle(Press()).disabled(i.isTemp).opacity(i.isTemp ? 0.6 : 1).modifier(PlannerActions(entry: PlannerEntry(i)))
                    }
                }
            }
        }
        .overlay { if over { RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous).strokeBorder(Color.ink, style: StrokeStyle(lineWidth: 2, dash: [6, 5])) } }
        .dropDestination(for: String.self) { ids, _ in ids.first.map { PlannerStore.shared.move($0, to: nil) }; return true } isTargeted: { over = $0 }
    }
}
