import SwiftUI

/// What stands under the words of a post. Each fact is a chip with its value on it, and one at a time opens to be changed.
enum JobPart: String, CaseIterable, Identifiable {
    case product, goal, budget, people, due, platforms, followers
    var id: String { rawValue }

    /// the facts that can be wrong, with the place in the form that says so
    var spot: JobDraft.Spot? { switch self { case .product: .product; case .budget: .budget; case .due: .due; case .platforms: .platforms; default: nil } }
    static func holding(_ s: JobDraft.Spot) -> JobPart? { allCases.first { $0.spot == s } }

    var name: String { switch self { case .product: "สินค้า"; case .goal: "งาน"; case .budget: "งบ"; case .people: "รับ"; case .due: "ส่งงาน"; case .platforms: "ลงที่"; case .followers: "ผู้ติดตาม" } }
    @MainActor func value(_ d: JobDraft) -> String {
        let f = d.f
        switch self {
        case .product: let p = d.trimmed(f.product); return p.isEmpty ? "ยังไม่ได้ใส่" : p
        case .goal: return Labels.jobGoal[f.goal]
        case .budget: return f.top <= 0 ? "ยังไม่ได้ใส่" : f.budgetMin > 0 && f.budgetMin < f.top ? Fmt.baht(f.budgetMin, f.top) : Fmt.baht(f.top)
        case .people: return "\(Int(f.people)) คน"
        case .due: return f.due == nil ? "ยังไม่ได้เลือก" : Fmt.thai(f.due)
        case .platforms: return f.platforms.isEmpty ? "ยังไม่ได้เลือก" : f.platforms.map { Labels.platforms[$0] }.joined(separator: ", ")
        case .followers: return f.followerMin > 0 ? "\(Fmt.count(f.followerMin)) ขึ้นไป" : "ไม่กำหนด"
        }
    }
}

struct JobFactsPart: View {
    @Bindable var d: JobDraft
    @Binding var part: JobPart?
    private var rush: Binding<Bool> { Binding { d.f.due.map { $0 <= JobDraft.day(2) } ?? false } set: { d.f.due = JobDraft.day($0 ? 2 : 14) } }

    var body: some View {
        FormCard("ข้อมูลที่ขึ้นใต้โพสต์") {
            ChipWrap { ForEach(JobPart.allCases) { p in chip(p) } }
            if let part { Hairline(); fields(part) }
        }
    }

    private func chip(_ p: JobPart) -> some View {
        let open = part == p, bad = p.spot.map { d.bad[$0] != nil } ?? false, value = p.value(d)
        return Button { Haptic.pick(); withAnimation(.move) { part = open ? nil : p } } label: {
            HStack(spacing: 6) {
                Text(p.name).foregroundStyle(bad ? .bad : .ink2).layoutPriority(1)
                Text(value).font(.app(.small, .medium)).monospacedDigit()
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold)).rotationEffect(.degrees(open ? 180 : 0))
            }
            .font(.app(.small)).lineLimit(1).minimumScaleFactor(0.97).foregroundStyle(bad ? .bad : .ink).padding(.horizontal, 14).frame(minHeight: Metrics.touch)
            .background(open ? .white : .n100, in: .capsule)
            .overlay { Capsule().strokeBorder(bad ? Color.bad : .ink, lineWidth: 1.5).opacity(open || bad ? 1 : 0) }
            .contentShape(.capsule)
        }
        .buttonStyle(Press()).accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton).accessibilityLabel(p.name).accessibilityValue(value).accessibilityHint(open ? "เปิดอยู่" : "แตะเพื่อแก้")
    }

    @ViewBuilder private func fields(_ p: JobPart) -> some View {
        switch p {
        case .product: JobProductFields(d: d)
        case .goal: VStack(spacing: 10) { ForEach(Labels.jobGoal.items) { g in OptionBox(title: g.label, text: Labels.jobGoalSub[g.id], on: d.f.goal.rawValue == g.id) { withAnimation(.move) { d.pick(CampaignGoal(rawValue: g.id)) } } } }
        case .budget: JobBudgetFields(d: d)
        case .people: StepInput("รับกี่คน", value: $d.f.creatorsWanted, in: 1...50, unit: "คน")
        case .due:
            VStack(alignment: .leading, spacing: 7) {
                DayInput("ส่งงานภายใน", day: $d.f.due, from: Fmt.calendar.startOfDay(for: .now), clears: false)
                if let e = d.bad[.due] { Text(e).font(.app(.small)).foregroundStyle(.bad) }
            }
            .id(JobDraft.Spot.due)
            SwitchRow("งานด่วน ส่งภายใน 48 ชั่วโมง", sub: "ประกาศจะติดป้ายงานด่วน ครีเอเตอร์อาจเสนอราคาสูงกว่าปกติ", on: rush)
        case .platforms: Field(d.f.goal == .ugcAds ? "จะเอาคลิปไปใช้ที่ไหน" : "ให้ลงช่องทางไหน", error: d.bad[.platforms]) { ChipPicks(Labels.platforms, picked: $d.f.platforms, max: 4) }.id(JobDraft.Spot.platforms)
        case .followers: NumberInput("ผู้ติดตามขั้นต่ำ (ไม่บังคับ)", value: $d.f.followerMin, unit: "คน", help: "เว้นว่างไว้ถ้ารับทุกขนาดช่อง")
        }
    }
}
