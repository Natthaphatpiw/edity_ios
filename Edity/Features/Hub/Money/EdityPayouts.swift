import SwiftUI

/// What Edity itself owes or has paid: work hired on Edity, style packs, template royalties.
struct EdityPayouts: View {
    let summary: FinanceSummary
    let fill: () -> Void
    @State private var list: Pages<Paged<Payout>>

    init(_ f: FinanceSummary, fill: @escaping () -> Void) { summary = f; self.fill = fill; _list = State(initialValue: Self.pages(f)) }

    /// the summary brings the first page: what is still owed, and what was paid in its year
    static func pages(_ f: FinanceSummary) -> Pages<Paged<Payout>> {
        Pages("/v1/hub/finance/payouts", ["year": String(Int(f.year))], first: Paged(f.payouts, f.payoutsPage))
    }
    private func state(_ p: Payout) -> String { (p.status == "paid" ? "โอนแล้ว" : p.status == "void" ? "ยกเลิก" : "รอ Edity โอน") + ((p.paidAt ?? "").isEmpty ? "" : " \(Fmt.thai(p.paidAt))") }

    var body: some View {
        let payouts = list.items
        Card {
            CardHead("เงินจาก Edity \(Fmt.number(Double(list.total)))", sub: "งานที่จ้างผ่าน Edity และยอดขายของคุณบน Edity โอนในปี \(Books.be(Int(summary.year))) รวมรายการที่ยังรอโอน ไม่รวมในยอดด้านบน")
            if !summary.taxInfo.canBePaid, payouts.contains(where: { $0.status == "pending" }) {
                Note("ใส่พร้อมเพย์หรือเลขบัญชีก่อน Edity จึงโอนให้ได้", .warn)
                Button("ไปใส่เลย", action: fill).buttonStyle(.line)
            }
            Rows(payouts) { p in
                Beside(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(p.label).font(.app(.body, .medium)).foregroundStyle(.ink)
                        FactLine("ยอดเต็ม \(Fmt.baht(p.grossThb))", "ค่าบริการ \(Fmt.baht(p.feeThb))", p.whtThb > 0 ? "ภาษีหัก ณ ที่จ่าย \(Fmt.baht(p.whtThb))" : nil)
                        Tag(state(p), p.status == "paid" ? .good : .plain)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(Fmt.baht(p.toAccount)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
                }
                .padding(.vertical, 12)
            }
            MoreRows(list, taps: true)
        }
        .onChange(of: summary.payouts) { list = Self.pages(summary) }
    }
}
