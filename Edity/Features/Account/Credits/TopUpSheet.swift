import SwiftUI

/// Choosing how many credits, or Pro, and paying without leaving the sheet. Where digital goods cannot be sold
/// it only says what credits are for: no price, no link.
struct TopUpSheet: View {
    private struct Choice: Equatable { let kind: PaymentKind; let id: String }
    @State private var catalog = Loader<PaymentCatalog> { try await API.get("/v1/payments/catalog") }
    @State private var picked: Choice?
    @State private var paying: Choice?
    @State private var session = Session.shared
    @State private var config = AppConfig.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let p = paying { CheckoutPanel(kind: p.kind, itemId: p.id, back: { withAnimation(.move) { paying = nil } }) }
        else if !config.digitalSales { explained }
        else { choices }
    }

    private var left: String? { session.user.map { session.freeAI ? "ตอนนี้ใช้ AI ได้ฟรี" : "ตอนนี้เหลือ \(Fmt.number($0.credits)) เครดิต" } }

    private var explained: some View {
        Panel("เครดิต AI", left) {
            Points(["เครดิตใช้เฉพาะตอนให้ AI ทำงาน งานที่ไม่สำเร็จไม่คิดเครดิต", "ตัดต่อเองใน Editor และเทมเพลตฟรีไม่ใช้เครดิต"])
            Button("ปิด") { dismiss() }.buttonStyle(.lineLarge)
        }
    }

    private var choices: some View {
        Panel("เติมเครดิต", left) {
            Load(catalog) { c in
                let on = picked ?? c.creditPacks.first.map { Choice(kind: .credits, id: $0.id) }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(c.creditPacks) { p in
                        OptionBox(title: "\(Fmt.number(p.credits)) เครดิต", text: Fmt.baht(p.priceThb), foot: p.bonus > 0 ? "รวมแถม \(Fmt.number(p.bonus))" : nil, on: on == Choice(kind: .credits, id: p.id)) { picked = Choice(kind: .credits, id: p.id) }
                    }
                }
                if !session.isPro {
                    OptionBox(title: "Edity Pro 30 วัน \(Fmt.baht(c.proPlan.priceThb))", text: "ได้ \(Fmt.number(c.proPlan.monthlyCredits)) เครดิต คลังวิดีโอใหญ่ขึ้น และค่าบริการรับงานเหลือครึ่งเดียว", on: on?.kind == .proPlan) { picked = Choice(kind: .proPlan, id: "") }
                }
                Button("ไปชำระเงิน \(Fmt.baht(price(on, c)))") { withAnimation(.move) { paying = on } }.buttonStyle(.inkLarge).disabled(on == nil)
            } skeleton: { Bone(height: 250, radius: 18) }
        }
    }

    private func price(_ c: Choice?, _ all: PaymentCatalog) -> Double { c?.kind == .proPlan ? all.proPlan.priceThb : all.creditPacks.first { $0.id == c?.id }?.priceThb ?? 0 }
}
