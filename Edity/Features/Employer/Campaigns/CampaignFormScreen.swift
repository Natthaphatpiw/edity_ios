import SwiftUI

/// A new campaign, one that runs on a paid clip pack, or the terms of an existing one.
struct CampaignFormScreen: View {
    /// what the form has to know before it can open
    struct Setup {
        var plan: EmployerPlanState
        var campaign: Campaign?
        var pack: UgcPackDef?
        var order: UgcPackOrder?
        var category: MarketCategory?
    }
    let pack: String?
    let id: String?
    @State private var setup: Loader<Setup>

    init(pack: String? = nil, id: String? = nil) {
        self.pack = pack; self.id = id
        _setup = State(initialValue: Loader {
            async let plan = EmployerPlans.shared.fetch()
            if let id {
                let d: CampaignDetail = try await API.get("/v1/employer/campaigns/\(id)")
                var s = Setup(plan: try await plan, campaign: d.campaign)
                if let p = d.pack {
                    let shelf: PackShelf = try await API.get("/v1/employer/packs", ["limit": "1"])
                    s.pack = shelf.packs.first { $0.id.rawValue == p.packId }
                    s.order = UgcPackOrder(id: p.id, packId: .init(rawValue: p.packId), clipsTotal: p.clipsTotal, clipsUsed: p.clipsUsed)
                }
                return s
            }
            let mine: MyEmployer = try await API.get("/v1/employer/profile")
            var s = Setup(plan: try await plan, category: mine.employer?.categories.first)
            if let pack {
                var shelf: PackShelf = try await API.get("/v1/employer/packs", ["limit": "50"])
                // one that still needs a campaign is among the first; a link can lead to an older one
                if shelf.nextCursor != nil, !shelf.items.contains(where: { $0.id == pack }) { shelf.items = try await Pages<PackShelf>("/v1/employer/packs").all() }
                s.order = shelf.items.first { $0.id == pack }
                s.pack = shelf.pack(s.order)
            }
            return s
        })
    }

    private var title: String { id == nil ? "สร้างแคมเปญ" : "แก้แคมเปญ" }

    var body: some View {
        EmployerGate {
            Group {
                if let s = setup.value {
                    if pack != nil, let used = s.order?.campaignId { gone("แพ็กนี้เปิดแคมเปญไปแล้ว", "ไปที่แคมเปญ", .campaign(used)) }
                    else if pack != nil, s.pack == nil { gone("ไม่พบแพ็กคลิปนี้ในบัญชีของคุณ", "ดูแพ็กคลิป", .packs) }
                    else { CampaignForm(setup: s, title: title) }
                } else {
                    Screen(title) { Card { if case .failed(let t) = setup.phase { Trouble(text: t) { Task { await setup.load() } } } else { RowSkeleton().accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") } } }
                }
            }
            .task { if setup.value == nil { await setup.load() } }
        }
    }

    private func gone(_ text: String, _ button: String, _ route: Route) -> some View {
        Screen("สร้างแคมเปญจากแพ็ก") { Card { EmptyNote(.layers, text, button: button) { Router.shared.replace(route) } } }
    }
}

/// What was typed into a new campaign stays until it is made, so a swipe back does not lose it.
@MainActor private enum KeptDraft { static var last: (key: String, draft: CampaignDraft)? }

/// Three short steps: what it is, the brief, then money and dates. The cost of one creator stays in view at the foot.
private struct CampaignForm: View {
    let setup: CampaignFormScreen.Setup
    let title: String
    private let start: CampaignDraft
    private let key: String
    @State private var d: CampaignDraft
    @State private var step = 0
    @State private var errors: [CampaignDraft.Part: String] = [:]
    @State private var limit: String?
    @State private var warnings: [String] = []
    @State private var plans = EmployerPlans.shared
    @FocusState private var focus: CampaignDraft.Part?
    private struct Answer: Decodable { var campaign: Campaign; var askedAgain: Double? }

    static let steps = ["สินค้าและรูปแบบงาน", "บรีฟ", "ค่าจ้างและเวลา"]

    init(setup: CampaignFormScreen.Setup, title: String) {
        self.setup = setup; self.title = title
        start = setup.campaign.map { CampaignDraft($0) } ?? CampaignDraft(category: setup.category, pack: setup.pack, clips: setup.order?.clipsTotal)
        key = (Session.shared.user?.id ?? "") + (setup.order?.id ?? "")
        let kept = setup.campaign == nil && KeptDraft.last?.key == key ? KeptDraft.last?.draft : nil
        _d = State(initialValue: kept ?? start)
    }

    private var editing: Bool { setup.campaign != nil }
    private var plan: EmployerPlanInfo { (plans.state ?? setup.plan).current }
    private var problems: [CampaignDraft.Part: String] { d.problems(max: most, pack: setup.pack != nil) }
    private var most: Double { max(plan.maxCreatorsPerCampaign, setup.campaign?.creatorsWanted ?? 0) }

    var body: some View {
        Screen(title) {
            StepChips(step: step, free: editing) { go($0) }
            switch step {
            case 0: CampaignProductStep(d: $d, errors: errors, problems: problems, focus: $focus, packed: setup.pack != nil, agency: (plans.state ?? setup.plan).plan == .agency, intro: intro)
            case 1: CampaignBriefStep(d: $d, errors: errors, problems: problems, focus: $focus, warnings: $warnings, fixedPrice: setup.pack != nil)
            default:
                CampaignMoneyStep(d: $d, errors: errors, problems: problems, focus: $focus, plan: plan, most: most, packed: setup.pack != nil, isNew: !editing)
                CampaignSummary(d: d, plan: plan, pack: setup.pack, clips: setup.order?.clipsTotal)
            }
        } bottom: {
            Beside(spacing: 16) {
                if setup.pack == nil, !editing, d.budget > 0 {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("คุณจ่ายต่อคน").font(.app(.tiny)).foregroundStyle(.n700)
                        Text(Fmt.baht(CampaignCost(d.budget, handoff: d.editableHandoff, feePct: plan.buyerFeePct).total)).oneLine().font(.app(.heading, .semibold)).foregroundStyle(.ink).monospacedDigit()
                    }
                    .fixedSize().accessibilityElement(children: .combine)
                }
                ActionButton(editing ? "บันทึกการแก้ไข" : step < 2 ? "ต่อไป" : "สร้างแคมเปญ", busy: "กำลังบันทึก") { try await send() }
            }
        }
        .id(step)
        .transformEnvironment(\.onClose) { if !editing, step > 0 { $0 = ScreenCloseAction { go(step - 1) } } }
        .asksBeforeLeaving(editing && d != start)
        .planLimit($limit)
        .onPaid(.employerPro) { await plans.load() }
        .onPaid(.agencyPlan) { await plans.load() }
        .task { await Fees.shared.load() }
        .onChange(of: d) { _, new in
            if !editing { KeptDraft.last = (key, new) }
            if !errors.isEmpty { let now = problems; errors = errors.reduce(into: [:]) { $0[$1.key] = now[$1.key] } }
        }
    }

    private var intro: String {
        if editing { return "งานที่จ้างไปแล้วยังใช้เงื่อนไขเดิม ถ้าแก้ค่าจ้าง กำหนดส่ง หรือข้อตกลง คนที่ตอบรับไว้แต่ยังไม่ได้จ้างจะถูกถามใหม่" }
        if let p = setup.pack { return "ใช้\(p.name)ที่ซื้อไว้ ค่าจ้างและสิทธิ์ยิงแอดเป็นไปตามแพ็ก เหลือแค่เขียนบรีฟ" }
        return "บรีฟเดียว จ้างครีเอเตอร์ได้หลายคน แล้วตามงานทุกคนในหน้าเดียว"
    }

    private func go(_ n: Int) { focus = nil; step = n }

    /// on the way forward only this step has to be right; the last button checks everything
    private func send() async throws {
        let last = step == 2 || editing
        let all = problems
        errors = last ? all : all.filter { $0.key.step == step }
        if let first = CampaignDraft.Part.allCases.filter({ errors[$0] != nil }).min(by: { $0.step < $1.step }) {
            Haptic.failed()
            if let t = errors[first] { AccessibilityNotification.Announcement(t).post() }
            if first.step != step { step = first.step }
            try? await Task.sleep(for: .milliseconds(120))
            focus = first
            return
        }
        guard last else { go(step + 1); return }
        focus = nil
        do {
            if let c = setup.campaign {
                let r: Answer = try await API.send("PATCH", "/v1/employer/campaigns/\(c.id)", d.body)
                let n = Int(r.askedAgain ?? 0)
                if n > 0 { CampaignNews.shared.said[c.id] = "บันทึกแล้ว เงื่อนไขเปลี่ยนไป เราถามครีเอเตอร์ \(n) คนที่ตอบรับไว้อีกครั้ง จ้างได้เมื่อเขาตอบ"; Haptic.done() } else { CampaignNews.shared.said[c.id] = nil; Toast.show("บันทึกแล้ว") }
                Router.shared.back()
            } else {
                var b = d.body
                b["publish"] = .bool(d.publish)
                if let o = setup.order { b["packOrderId"] = .string(o.id) }
                let r: Answer = try await API.send("POST", "/v1/employer/campaigns", b)
                KeptDraft.last = nil
                Haptic.done()
                Router.shared.replace(.campaign(r.campaign.id))
            }
        } catch where error.api?.needsPlan == true { limit = error.thai }
    }
}

/// what an edit did, said on the campaign's own screen until it is left
@MainActor @Observable
final class CampaignNews {
    static let shared = CampaignNews()
    var said: [String: String] = [:]
}

/// where the form is; going back is always open, going ahead goes through the button at the foot
private struct StepChips: View {
    let step: Int
    let free: Bool
    let go: (Int) -> Void
    var body: some View {
        ScrollViewReader { reader in
            ChipRow {
                ForEach(CampaignForm.steps.indices, id: \.self) { i in
                    let on = i == step, shut = !free && i > step
                    Button { Haptic.pick(); go(i) } label: {
                        HStack(spacing: 8) {
                            Text("\(i + 1)").font(.app(.small, .semibold)).monospacedDigit().foregroundStyle(.ink).frame(width: 28, height: 28).background(on ? .white : .n100, in: .circle)
                            Text(CampaignForm.steps[i]).font(.app(.label, on ? .medium : .regular)).foregroundStyle(on ? .white : .n700).lineLimit(1).minimumScaleFactor(0.97)
                        }
                        .padding(.leading, 8).padding(.trailing, 16).frame(minHeight: Metrics.touch).background(on ? Color.ink : .white, in: .capsule).lift()
                    }
                    .buttonStyle(Press()).disabled(shut).opacity(shut ? 0.7 : 1).id(i)
                    .accessibilityLabel("ขั้นที่ \(i + 1) \(CampaignForm.steps[i])").accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .onAppear { reader.scrollTo(step, anchor: .center) }
        }
        // past this the longest step is wider than a small phone
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}
