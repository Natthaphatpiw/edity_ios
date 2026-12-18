import SwiftUI

struct OpenPlannerEntry {
    let run: @MainActor (PlannerEntry) -> Void
    @MainActor func callAsFunction(_ entry: PlannerEntry) { run(entry) }
}

extension View {
    func onPlannerEntry(_ action: @escaping @MainActor (PlannerEntry) -> Void) -> some View {
        environment(\.openEntry, OpenPlannerEntry(run: action))
    }
}

extension EnvironmentValues {
    /// opens an entry: the item's form, or the order's room
    @Entry var openEntry = OpenPlannerEntry { _ in }
}

/// One entry as a list row: what kind it is, its title, where it stands, and the money if there is any.
struct PlannerRow: View {
    let entry: PlannerEntry
    var showDate = false
    /// says how many days late it is under the facts
    var explainsLate = false
    @Environment(\.openEntry) private var open
    @State private var reminders = PlannerReminders.shared

    private var facts: String {
        var f: [String] = []
        if entry.item?.isTemp == true { f.append("กำลังเพิ่ม") }
        if entry.kind == .order { f.append("ออเดอร์ Edity") }
        if !entry.brand.isEmpty { f.append(entry.brand) }
        if showDate, let d = entry.date { f.append(Fmt.thai(d)) }
        if let t = entry.item?.time { f.append(t) }
        return f.joined(separator: "  ")
    }

    var body: some View {
        Button { open(entry) } label: {
            Beside(alignment: .top, spacing: 14) {
                PlannerTile(entry: entry)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    (Text(entry.state.label).foregroundStyle(entry.state.tone) + Text(facts.isEmpty ? "" : "  " + facts).foregroundStyle(.ink2)).font(.app(.small))
                    if explainsLate, let late = entry.lateText { Text(late).font(.app(.small)).foregroundStyle(.bad) }
                    if let i = entry.item, let w = reminders.picked[i.id], reminders.moment(i, w) != nil {
                        Label { Text("เตือน" + w.label(timed: i.time != nil)) } icon: { Duo(.bell, 15) }.font(.app(.small)).foregroundStyle(.ink2).labelStyle(TightLabel())
                    }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                if entry.hasMoney {
                    EndColumn(spacing: 2) {
                        Text(Fmt.baht(entry.amount)).oneLine().font(.app(.body, .semibold)).monospacedDigit().foregroundStyle(.ink)
                        Text(Labels.payStatus[entry.paid ? "paid" : "waiting"]).font(.app(.small)).foregroundStyle(entry.paid ? .good : entry.late ? .bad : .ink2)
                    }
                    .fixedSize()
                } else if let p = entry.item?.platforms, !p.isEmpty { PlatformMarks(p, 16).padding(.top, 4) }
            }
            .padding(.vertical, 11).frame(minHeight: 60).contentShape(.rect)
        }
        .buttonStyle(RowPress())
        .disabled(entry.item?.isTemp == true)
        .opacity(entry.item?.isTemp == true ? 0.6 : 1)
        .modifier(PlannerActions(entry: entry))
    }
}

/// an icon sitting close to its words
struct TightLabel: LabelStyle { func makeBody(configuration: Configuration) -> some View { HStack(spacing: 5) { configuration.icon; configuration.title } } }

/// the square at the start of a row: the kind by icon and tint, red when its day has passed, a tick when nothing is left to do
struct PlannerTile: View {
    let entry: PlannerEntry
    var size: CGFloat = 44
    private var tint: Color { entry.late ? .badTint : entry.kind.tint }
    var body: some View {
        Duo(entry.kind.icon, (size * 0.5).rounded()).frame(width: size, height: size).background(tint, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous))
            .overlay(alignment: .bottomTrailing) { if entry.done { Image(systemName: "checkmark.circle.fill").font(.system(size: 17)).symbolRenderingMode(.palette).foregroundStyle(.white, .good).background(.white, in: .circle).offset(x: 4, y: 4) } }
            .accessibilityElement().accessibilityLabel(entry.kind.label)
    }
}

extension PlannerEntry.Kind { var tint: Color { switch self { case .content: .n100; case .job: .noteSky; case .order: .trackEffect; case .income: .goodTint } } }

/// What a long press offers, and dragging to another day or step.
struct PlannerActions: ViewModifier {
    let entry: PlannerEntry
    @State private var choosing = false

    func body(content: Content) -> some View {
        if let i = entry.item, !i.isTemp {
            content
                .contentShape(.contextMenuPreview, .rect(cornerRadius: 16, style: .continuous))
                .contextMenu { PlannerMenu(entry: entry, i: i, choosing: $choosing) }
                .draggable(i.id)
                .choosesDay($choosing, i)
        } else { content }
    }
}

extension View {
    func choosesDay(_ on: Binding<Bool>, _ i: PlannerItem) -> some View {
        sheet(isPresented: on) { DayPanel(title: "ย้ายไปวันไหน", day: Binding { i.day } set: { PlannerStore.shared.move(i.id, to: $0) }, from: nil, clears: true) }
    }
}

/// every command of an entry, behind a long press and behind three dots
struct PlannerMenu: View {
    let entry: PlannerEntry
    let i: PlannerItem
    @Binding var choosing: Bool
    @Environment(\.openEntry) private var open

    var body: some View {
        let store = PlannerStore.shared
        Button("เปิด", systemImage: "square.and.pencil") { open(entry) }
        if i.canFinish { Button("เสร็จแล้ว", systemImage: "checkmark.circle") { store.finish(i) } }
        Menu("ย้ายวัน", systemImage: "calendar") {
            if i.day != Day.today { Button("วันนี้") { store.move(i.id, to: Day.today) } }
            Button("พรุ่งนี้") { store.move(i.id, to: Day.add(Day.today, 1)) }
            if let d = i.day { Button("เลื่อนไปอีก 7 วัน") { store.move(i.id, to: Day.add(d, 7)) } }
            Button("เลือกวัน") { choosing = true }
            if i.day != nil { Button("เอาวันออก") { store.move(i.id, to: nil) } }
        }
        if i.kind != .income {
            Picker(selection: Binding { i.status } set: { if $0 != i.status { store.change(i.id, ["status": .string($0.rawValue)]) } }) { ForEach(Labels.plannerStatus.items) { Text($0.label).tag(PlannerStatus(rawValue: $0.id)) } } label: { Label("ย้ายไปขั้น", systemImage: "arrow.right.circle") }.pickerStyle(.menu)
        }
        if i.kind == .job {
            Picker(selection: Binding { i.stage } set: { if $0 != i.stage { store.change(i.id, ["crmStage": .string($0.rawValue)]) } }) { ForEach(Labels.crmStages.items) { Text($0.label).tag(CrmStage(rawValue: $0.id)) } } label: { Label("ดีลถึงขั้นไหน", systemImage: "person.line.dotted.person") }.pickerStyle(.menu)
        }
        if i.hasMoney {
            Button(i.pay == .paid ? "ยังไม่ได้รับเงิน" : "ได้รับเงินแล้ว", systemImage: "banknote") { store.change(i.id, ["pay": .string(i.pay == .paid ? "waiting" : "paid")]) }
        }
        Divider()
        Button("ลบ", systemImage: "trash", role: .destructive) { store.remove([i.id]) }
    }
}

extension PlannerItem {
    /// a clip or a job that is not posted yet; money has its own line, "ได้รับเงินแล้ว"
    var canFinish: Bool { kind != .income && status != .posted }
    /// where a deal stands; one that was never placed is read from its work and its money
    var stage: CrmStage {
        if let s = crmStage { return s }
        if status == .posted { return pay == .waiting ? .waitingPay : .done }
        if status == .idea { return .lead }
        return draftUrl != nil ? .draftSent : .producing
    }
}

extension PlannerOrder {
    var stage: CrmStage? {
        switch status {
        case .awaitingPayment: .quoted
        case .inProgress, .revisionRequested, .draftApproved: .producing
        case .draftSubmitted: .draftSent
        case .posted: .waitingPay
        case .completed: .done
        default: nil
        }
    }
}
