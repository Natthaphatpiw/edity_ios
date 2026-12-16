import Observation
import SwiftUI

/// `GET /v1/employer/plan`: the plan, what each plan changes, and what was used this month.
struct EmployerPlanState: Decodable, Sendable {
    var plan: EmployerPlanId = .free
    var until: String?
    var plans: [String: EmployerPlanInfo] = [:]
    var matchesThisMonth = 0.0
    /// work paid for in the last 30 days, baht
    var monthlySpendThb = 0.0
    /// what the lower fee of Employer Pro would have saved on that
    var proSavingsThb = 0.0

    enum CodingKeys: CodingKey { case plan, until, plans, matchesThisMonth, monthlySpendThb, proSavingsThb }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        plan = c.loose(.plan) ?? .free
        until = c.loose(.until)
        plans = c.loose(.plans) ?? [:]
        matchesThisMonth = c.loose(.matchesThisMonth) ?? 0
        monthlySpendThb = c.loose(.monthlySpendThb) ?? 0
        proSavingsThb = c.loose(.proSavingsThb) ?? 0
    }

    subscript(id: EmployerPlanId) -> EmployerPlanInfo? { plans[id.rawValue] }
    var current: EmployerPlanInfo { self[plan] ?? EmployerPlanInfo() }
    /// the one plan that lifts the limits of this one
    var next: EmployerPlanInfo? { plan == .free ? self[.pro] : plan == .pro ? self[.agency] : nil }
}

extension EmployerPlanId { var paymentKind: PaymentKind { self == .agency ? .agencyPlan : .employerPro } }

/// The plan is read by the brief box, the campaign form and the plan screen: one copy for all.
@MainActor @Observable
final class EmployerPlans {
    static let shared = EmployerPlans()
    private var kept: (owner: String, state: EmployerPlanState)?
    /// the plan of the account that is signed in now: fees are worked out with it
    var state: EmployerPlanState? { kept.flatMap { $0.owner == Session.shared.user?.id ? $0.state : nil } }
    func fetch() async throws -> EmployerPlanState {
        let me = Session.shared.user?.id ?? ""
        let s: EmployerPlanState = try await API.get("/v1/employer/plan")
        kept = (me, s)
        return s
    }
    func load() async { _ = try? await fetch() }
}

/// What the server said when a plan limit was reached, and the one plan that lifts it.
struct PlanLimitNote: View {
    let message: String
    /// closes the sheet this note stands in, before another screen opens
    var leave: (() -> Void)?
    var lifted: () -> Void = {}
    @State private var plans = EmployerPlans.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message).font(.app(.body, .medium)).foregroundStyle(.ink)
            if let next = plans.state?.next {
                Text("\(next.name) \(Fmt.baht(next.priceThb)) ต่อ 30 วัน: \(next.features.joined(separator: ", "))").font(.app(.small)).foregroundStyle(.n700)
                Flow(spacing: 8) {
                    if AppConfig.shared.digitalSales { Button("อัปเกรดเป็น \(next.name)") { after { Router.shared.sheet = .checkout(next.id.paymentKind, itemId: "") } }.buttonStyle(.inkSmall) }
                    Button("เทียบแพ็กเกจ") { after { Router.shared.go(.employerPlan) } }.buttonStyle(.lineSmall)
                }
                .environment(\.inCard, false)
            }
        }
        .padding(16).frame(maxWidth: .infinity, alignment: .leading)
        .background(.noteSky, in: .rect(cornerRadius: 18, style: .continuous))
        .task { await plans.load() }
        .onPaid(.employerPro) { await plans.load(); lifted() }
        .onPaid(.agencyPlan) { await plans.load(); lifted() }
    }

    private func after(_ go: @escaping @MainActor () -> Void) { if let leave { afterClosing(leave, go) } else { go() } }
}

extension View {
    /// the same note as a small sheet, for a screen whose button is at its foot; `leave` also closes the sheet that asked
    func planLimit(_ text: Binding<String?>, leave: (() -> Void)? = nil) -> some View {
        sheet(isPresented: Binding { text.wrappedValue != nil } set: { if !$0 { text.wrappedValue = nil } }) {
            Panel("ต้องใช้แพ็กเกจที่สูงขึ้น") { PlanLimitNote(message: text.wrappedValue ?? "", leave: { text.wrappedValue = nil; leave?() }) }
        }
    }
}
