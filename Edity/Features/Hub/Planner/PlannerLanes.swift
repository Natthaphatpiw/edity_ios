import SwiftUI

/// One step of a board and what stands on it.
struct PlannerLane: Identifiable {
    let id: String
    let title: String
    let entries: [PlannerEntry]
    var sum = 0.0
}

/// The same items as a pipeline, one column per step. Cards move by dragging or by the menu on them.
struct PlannerLanes: View {
    let lanes: [PlannerLane]
    let empty: (PlannerLane) -> String
    /// true on the deal board: the client is the name of a card
    var deals = false
    let move: (String, String) -> Void
    @State private var over: String?

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(lanes) { lane in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(lane.title).font(.app(.lead, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                            Text("\(lane.entries.count)").font(.app(.body)).monospacedDigit().foregroundStyle(.ink2)
                            Spacer(minLength: 4)
                            if lane.sum > 0 { Text(Fmt.baht(lane.sum)).oneLine().font(.app(.label, .medium)).monospacedDigit().foregroundStyle(.ink) }
                        }
                        .padding(.horizontal, 6)
                        ForEach(lane.entries) { PlannerCard(entry: $0, deal: deals, steps: deals ? Labels.crmStages : Labels.plannerStatus, step: lane.id, move: move) }
                        if lane.entries.isEmpty { Text(over == lane.id ? "วางที่นี่" : empty(lane)).font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 6).padding(.vertical, 10) }
                    }
                    .padding(8).frame(width: 280, alignment: .topLeading).frame(minHeight: 260, alignment: .top)
                    .background(over == lane.id ? Color.noteSky : .clear, in: .rect(cornerRadius: 28, style: .continuous))
                    .contentShape(.rect)
                    .dropDestination(for: String.self) { ids, _ in ids.first.map { move($0, lane.id) }; return true } isTargeted: { over = $0 ? lane.id : over == lane.id ? nil : over }
                }
            }
            .scrollTargetLayout().padding(.horizontal, Metrics.gutter - 8)
        }
        .scrollTargetBehavior(.viewAligned).scrollIndicators(.hidden).padding(.horizontal, -Metrics.gutter)
    }
}

private struct PlannerCard: View {
    let entry: PlannerEntry
    let deal: Bool
    let steps: LabelMap
    let step: String
    let move: (String, String) -> Void
    @Environment(\.openEntry) private var open

    private var name: String { deal && !entry.brand.isEmpty ? entry.brand : entry.title }
    private var line: String {
        if entry.order != nil { return "งานบน Edity \(entry.state.label)" }
        return deal ? (entry.brand.isEmpty ? "" : entry.title) : [entry.kind == .job ? entry.kind.label : "", entry.brand].filter { !$0.isEmpty }.joined(separator: " ")
    }
    private var late: Bool { entry.item?.workLate(Day.today) ?? entry.late }
    private var when: String { entry.date.map { Fmt.thai($0) + (entry.item?.time.map { " \($0)" } ?? "") + (late ? " เลยกำหนด" : "") } ?? "ยังไม่ลงวัน" }

    var body: some View {
        let temp = entry.item?.isTemp == true
        Card(padding: 14, spacing: 8) {
            Button { open(entry) } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text(name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(3)
                    if !line.isEmpty { Text(line).font(.app(.small)).foregroundStyle(.ink2).lineLimit(2) }
                    if entry.item != nil { Text(when).font(.app(.small)).monospacedDigit().foregroundStyle(late ? .bad : .ink2) }
                    if !deal, let c = entry.item?.checklist, !c.isEmpty { Text("ทำแล้ว \(c.filter(\.done).count)/\(c.count)").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
                    if entry.hasMoney || (deal && entry.amount > 0) {
                        (Text(Fmt.baht(entry.amount)).font(.app(deal ? .lead : .body, .semibold)).foregroundStyle(.ink) + Text(deal ? "" : "  " + Labels.payStatus[entry.paid ? "paid" : "waiting"]).font(.app(.small)).foregroundStyle(entry.paid ? .good : .ink2)).monospacedDigit().padding(.top, 2)
                    }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
            }
            .buttonStyle(Press())
            if let i = entry.item {
                HStack(spacing: 8) {
                    if temp { Text("กำลังเพิ่ม").font(.app(.small)).foregroundStyle(.ink2) } else {
                        StepMenu(title: "ย้าย “\(name)” ไปขั้น", steps: steps, value: step) { move(i.id, $0) }
                    }
                    Spacer(minLength: 0)
                    if !deal { PlatformMarks(i.platforms, 16) }
                }
            }
        }
        .disabled(temp).opacity(temp ? 0.6 : 1)
        .modifier(PlannerActions(entry: entry))
    }
}

/// a small pill that changes one thing in place: the step of a clip, whether the money is in
struct StepMenu: View {
    let title: String
    let steps: LabelMap
    let value: String
    var tone: Color = .ink
    let pick: (String) -> Void
    var body: some View {
        Menu {
            Picker(title, selection: Binding { value } set: { if $0 != value { pick($0) } }) { ForEach(steps.items) { Text($0.label).tag($0.id) } }
        } label: {
            HStack(spacing: 6) { Text(steps[value]).font(.app(.small, .medium)).lineLimit(1); Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold)) }
                .foregroundStyle(tone).padding(.horizontal, 14).frame(minHeight: Metrics.touch).background(.n100, in: .capsule).contentShape(.capsule)
        }
        .accessibilityLabel(title).accessibilityValue(steps[value])
    }
}

extension PlannerLane {
    /// the steps of making a clip. Income has none, so it is not on the board
    static func board(_ items: [PlannerItem], month: String) -> [PlannerLane] {
        let work = items.filter { $0.kind != .income && ($0.day.map(Day.month) ?? month) == month }.map { PlannerEntry($0) }.sorted(by: PlannerEntry.order)
        return Labels.plannerStatus.items.map { s in PlannerLane(id: s.id, title: s.label, entries: work.filter { $0.item?.status.rawValue == s.id }) }
    }

    /// paid work from the first message to the money: open deals of any month, finished ones of this month only
    static func deals(_ items: [PlannerItem], _ orders: [PlannerOrder], month: String) -> [PlannerLane] {
        func keep(_ stage: CrmStage, _ day: String?) -> Bool { stage != .done || day == nil || Day.month(day!) == month }
        let mine = items.filter { $0.kind == .job && keep($0.stage, $0.paidAt.map { String($0.prefix(10)) } ?? $0.day) }.map { PlannerEntry($0) }.sorted(by: PlannerEntry.order)
        let theirs = orders.filter { o in o.stage.map { keep($0, o.date) } ?? false }.map { PlannerEntry($0) }
        return Labels.crmStages.items.map { s in
            let l = theirs.filter { $0.order?.stage?.rawValue == s.id } + mine.filter { $0.item?.stage.rawValue == s.id }
            return PlannerLane(id: s.id, title: s.label, entries: l, sum: PlannerSums.total(l))
        }
    }
}
