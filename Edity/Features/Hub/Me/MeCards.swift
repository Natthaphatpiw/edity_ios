import SwiftUI

/// who is signed in, and the way to the page others see
struct MeHead: View {
    let user: User
    let creator: CreatorProfile?
    @Environment(\.dynamicTypeSize) private var type
    private var open: Bool { creator?.status == "published" }
    private var plan: String { user.plan == .pro ? "Pro" + ((user.planUntil ?? "").isEmpty ? "" : " ถึง \(Fmt.thai(user.planUntil))") : "แพ็กเกจฟรี" }

    var body: some View {
        Button { if let c = creator { Router.shared.go(open ? .creator(c.handle) : .hubProfile) } else { Router.shared.go(.settings) } } label: {
            HStack(spacing: 14) {
                Avatar(creator?.name ?? user.name, image: creator?.avatar ?? user.image, size: 64)
                VStack(alignment: .leading, spacing: 3) {
                    PersonName(creator?.name ?? user.name, verified: creator?.verified ?? false, step: .heading)
                    Text(creator == nil ? user.email : open ? "ดูแบบที่นายจ้างเห็น" : "ฉบับร่าง ยังไม่มีใครเห็น").font(.app(.small)).foregroundStyle(.n700).lineLimit(type.isAccessibilitySize ? 3 : 1)
                    Text(plan).font(.app(.small)).foregroundStyle(.n700)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).foregroundStyle(.n400).accessibilityHidden(true)
            }
            .padding(.horizontal, 4).contentShape(.rect)
        }
        .buttonStyle(Press()).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    }
}

/// the month's money and the credits left, on the one sky card of the tab
struct MeMoney: View {
    let user: User
    let sums: PlannerSums?
    let reading: Bool
    /// a creator, or someone who writes their income down, sees the month first
    let earns: Bool
    private var month: Bool { sums.map { earns || $0.paidTotal + $0.waitingTotal > 0 } ?? (earns && reading) }

    var body: some View {
        Card(.sky, spacing: 14) {
            if month {
                Button { Router.shared.go(.finance) } label: {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("รายรับเดือนนี้").font(.app(.label)).foregroundStyle(.n700)
                            Text(sums.map { Fmt.baht($0.paidTotal) } ?? "฿0").font(.app(.hero, .semibold)).monospacedDigit().foregroundStyle(.ink).redacted(reason: sums == nil ? .placeholder : [])
                            if let s = sums { Text(s.waitingTotal > 0 ? "รอรับอีก \(Fmt.baht(s.waitingTotal))" : "ไม่มียอดที่รอรับ").font(.app(.label, .medium)).monospacedDigit().foregroundStyle(.ink) }
                            Text("นับจากแพลนเนอร์และออเดอร์บน Edity").font(.app(.small)).foregroundStyle(.n700)
                        }
                        Spacer(minLength: 12)
                        Duo(.wallet, 34).padding(.top, 4)
                    }
                    .multilineTextAlignment(.leading).contentShape(.rect)
                }
                .buttonStyle(Press()).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton).accessibilityHint("เปิดการเงินและภาษี")
                Rectangle().fill(.sky2.opacity(0.6)).frame(height: 1)
            }
            Beside(spacing: 12) {
                Button { Router.shared.go(.credits) } label: {
                    VStack(alignment: .leading, spacing: 0) { Text("เครดิต AI").font(.app(.small)).foregroundStyle(.n700); Text(creditLabel(user)).font(.app(month ? .lead : .title, .semibold)).monospacedDigit().foregroundStyle(.ink) }
                        .frame(maxWidth: .infinity, minHeight: Metrics.touch, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(Press()).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
                if AppConfig.shared.digitalSales { Button("เติมเครดิต") { Router.shared.sheet = .topUp }.buttonStyle(.line) }
            }
        }
    }
}

/// the first step that is still missing, with what is done of it
struct StepCard: View {
    let step: MeDesk.Step
    var body: some View {
        Card {
            CardHead(step.title, sub: step.text)
            if let missing = step.missing {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Labels.profileField.items) { item in
                        let done = !missing.contains(item.id)
                        HStack(alignment: .firstTextBaseline, spacing: 10) { Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? .good : .n400).accessibilityHidden(true); Text(item.label).foregroundStyle(done ? .ink2 : .ink) }
                            .font(.app(.body)).accessibilityElement(children: .combine).accessibilityValue(done ? "ครบแล้ว" : "ยังไม่ครบ")
                    }
                }
            }
            Button(step.button) { Router.shared.go(step.route) }.buttonStyle(.inkLarge).padding(.top, 4)
        }
    }
}

/// Whether employers may send work now. Off means "ปิดรับงานชั่วคราว" on the public page.
struct OpenForWork: View {
    let creator: CreatorProfile
    @State private var now: String
    @State private var busy = false
    init(creator: CreatorProfile) { self.creator = creator; _now = State(initialValue: creator.availability) }

    var body: some View {
        Card(spacing: 8) {
            SwitchRow("เปิดรับงาน", sub: Labels.availability[now], on: Binding { now != "closed" } set: { set($0 ? "open" : "closed") }).padding(.vertical, -6)
            if now != "closed" { ChipWrap { ForEach(Labels.availability.items.filter { $0.id != "closed" }) { a in Chip(a.label, on: now == a.id) { set(a.id) } } } }
        }
        .allowsHitTesting(!busy)
        .onChange(of: creator.availability) { _, v in if !busy { now = v } }
    }

    private func set(_ to: String) {
        guard to != now else { return }
        let was = now
        withAnimation(.move) { now = to }
        busy = true
        Task {
            defer { busy = false }
            do {
                try await API.tell("PUT", "/v1/hub/profile", JSONValue.object(["availability": .string(to)]))
                Haptic.done()
                await Session.shared.refresh()
            } catch { withAnimation(.move) { now = was }; Problem.show(error) }
        }
    }
}

/// the next things in the planner, by day
struct ComingUp: View {
    let items: [PlannerItem]
    var body: some View {
        Card {
            CardHead("ที่จะถึงในแพลนเนอร์", more: "เปิดแพลนเนอร์") { Router.shared.go(.planner) }
            if items.isEmpty {
                Text("ยังไม่มีรายการที่ลงวันไว้").font(.app(.body)).foregroundStyle(.ink2)
            } else { Rows(items) { i in line(i) }.padding(.vertical, -4) }
        }
    }

    private func line(_ i: PlannerItem) -> some View {
        let day = i.day ?? "", today = day == Day.today, part = Fmt.thai(day).split(separator: " ")
        return Button { Router.shared.go(.plannerItem(i.id)) } label: {
            HStack(spacing: 14) {
                VStack(spacing: 0) { Text(part.first.map(String.init) ?? "").font(.app(.heading, .semibold)).monospacedDigit().foregroundStyle(.ink); Text(today ? "วันนี้" : part.dropFirst().first.map(String.init) ?? "").font(.app(.tiny)).foregroundStyle(today ? .alert : .ink2) }.frame(minWidth: 40)
                Capsule().fill(PlannerEntry(i).kind.dot).frame(width: 4, height: 34).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(i.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    FactLine(i.time, i.brand, Labels.plannerStatus[i.status])
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10).contentShape(.rect)
        }
        .buttonStyle(RowPress()).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    }
}
