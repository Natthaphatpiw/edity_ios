import SwiftUI

/// What the employer pays today, and what each plan changes. Every figure comes from the server.
struct EmployerPlanScreen: View {
    private struct Both { var plan: EmployerPlanState; var closed: Bool }
    @State private var both = Loader<Both> {
        async let catalog: PaymentCatalog? = try? API.get("/v1/payments/catalog")
        let plan = try await EmployerPlans.shared.fetch()
        return Both(plan: plan, closed: await catalog?.mode == "closed")
    }
    private static let order: [EmployerPlanId] = [.free, .pro, .agency]

    var body: some View {
        EmployerGate {
            Screen("แพ็กเกจ", refresh: { await both.load() }) {
                Load(both) { v in content(v.plan, closed: v.closed || !AppConfig.shared.payments) } skeleton: { Card { RowSkeleton() } }
            }
            .onPaid(.employerPro) { await bought(.pro) }
            .onPaid(.agencyPlan) { await bought(.agency) }
        }
    }

    private func bought(_ id: EmployerPlanId) async { await both.load(); Toast.show("\(both.value?.plan[id]?.name ?? "แพ็กเกจ")ใช้งานได้แล้ว") }

    @ViewBuilder private func content(_ s: EmployerPlanState, closed: Bool) -> some View {
        Text("ใช้ฟรีได้ตลอด แพ็กเกจแบบจ่ายเงินลดค่าบริการต่องานและเพิ่มจำนวนครีเอเตอร์ต่อแคมเปญ").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
        now(s)
        ForEach(Self.order) { id in if let p = s[id] { plan(p, id, s, closed: closed) } }
        if AppConfig.shared.digitalSales || closed {
            Text(closed ? "ตอนนี้ยังไม่เปิดรับชำระเงิน แพ็กเกจฟรีใช้ได้ตามปกติ" : "จ่ายครั้งเดียวต่อ 30 วัน ไม่ตัดเงินเองเดือนถัดไป" + carriesOver(s)).font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
        }
    }

    private func carriesOver(_ s: EmployerPlanState) -> String {
        guard s.plan == .pro, s.until != nil, let pro = s[.pro], let agency = s[.agency] else { return "" }
        return " ถ้าเปลี่ยนเป็น \(agency.name) วันที่เหลือของ\(pro.name)จะแปลงเป็นวันเพิ่มให้ตามมูลค่า"
    }

    /// today's plan, what was used, and when the lower fee pays for itself
    private func now(_ s: EmployerPlanState) -> some View {
        let cur = s.current, free = s[.free], pro = s[.pro], endless = cur.aiMatchesPerMonth < 0
        let less = (free?.buyerFeePct ?? 0) - (pro?.buyerFeePct ?? 0)
        let even = less > 0 ? ((pro?.priceThb ?? 0) * 100 / less).rounded(.up) : 0
        return Card {
            VStack(spacing: 0) {
                figure("แพ็กเกจตอนนี้", cur.name, s.until.map { "ใช้ได้ถึง \(Fmt.thai($0))" } ?? (s.plan == .free ? nil : "ไม่มีวันหมดอายุ"))
                Hairline()
                figure("AI Match เดือนนี้", endless ? "\(Int(s.matchesThisMonth)) ครั้ง" : "\(Int(s.matchesThisMonth)) จาก \(Int(cur.aiMatchesPerMonth)) ครั้ง", endless ? "ไม่จำกัดจำนวนครั้ง" : nil)
                Hairline()
                figure("ค่าจ้างที่จ่ายใน 30 วัน", Fmt.baht(s.monthlySpendThb), s.plan == .free && s.proSavingsThb > 0 ? "\(pro?.name ?? "") จะลดค่าบริการได้ \(Fmt.baht(s.proSavingsThb))" : nil)
            }
            .padding(.vertical, -8)
            if s.plan == .free, even > 0, let pro {
                Text("ถ้านับเฉพาะค่าบริการ \(pro.name) คุ้มเมื่อจ้างเกินเดือนละ \(Fmt.baht(even)) ต่ำกว่านั้นใช้แบบฟรีประหยัดกว่า").font(.app(.small)).foregroundStyle(.n700).monospacedDigit().plate()
            }
        }
    }

    private func figure(_ name: String, _ value: String, _ sub: String?) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(name).font(.app(.label)).foregroundStyle(.ink2).frame(maxWidth: .infinity, alignment: .leading)
                Text(value).font(.app(.lead, .semibold)).foregroundStyle(.ink).monospacedDigit().multilineTextAlignment(.trailing)
            }
            if let sub { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
        }
        .padding(.vertical, 12).accessibilityElement(children: .combine)
    }

    private func plan(_ p: EmployerPlanInfo, _ id: EmployerPlanId, _ s: EmployerPlanState, closed: Bool) -> some View {
        let mine = id == s.plan, rank = { (x: EmployerPlanId) in Self.order.firstIndex(of: x) ?? 0 }, lower = rank(id) < rank(s.plan)
        /// given without an end date: there is nothing to renew or buy
        let forever = s.plan != .free && s.until == nil
        return Card {
            HStack { Text(p.name).font(.app(.heading, .semibold)).foregroundStyle(.ink); Spacer(); if mine { Tag("ใช้อยู่ตอนนี้", .ink) } }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Fmt.baht(p.priceThb)).oneLine().font(.app(.hero, .semibold)).foregroundStyle(.ink).monospacedDigit()
                if p.priceThb > 0 { Text("ต่อ 30 วัน").font(.app(.small)).foregroundStyle(.ink2) }
            }
            Hairline()
            Points(p.features)
            if id == .free { if !mine { foot("กลับมาใช้เองเมื่อแพ็กเกจหมดอายุ") } }
            else if lower || forever { if !mine { foot(lower ? "รวมอยู่ในแพ็กเกจของคุณแล้ว" : "ติดต่อทีม Edity เพื่อเปลี่ยนแพ็กเกจ") } }
            else if AppConfig.shared.digitalSales, !closed {
                Button(mine ? "ต่ออีก 30 วัน" : "เลือก \(p.name)") { Router.shared.sheet = .checkout(id.paymentKind, itemId: "") }
                    .buttonStyle(!mine && (id == .pro || s.plan == .pro) ? .inkLarge : .lineLarge).padding(.top, 4)
            }
        }
    }
    private func foot(_ t: String) -> some View { Text(t).font(.app(.small)).foregroundStyle(.ink2) }
}
