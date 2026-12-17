import SwiftUI

/// What Edity itself owes or has paid: work hired on Edity, style packs, template royalties.
struct EdityPayouts: View {
    let payouts: [Payout]
    let year: Int
    let canBePaid: Bool
    let fill: () -> Void

    static func rows(_ f: FinanceSummary) -> [Payout] { f.payouts.filter { $0.status == "pending" || $0.year == Int(f.year) } }
    private func state(_ p: Payout) -> String { (p.status == "paid" ? "โอนแล้ว" : p.status == "void" ? "ยกเลิก" : "รอ Edity โอน") + ((p.paidAt ?? "").isEmpty ? "" : " \(Fmt.thai(p.paidAt))") }

    var body: some View {
        Card {
            CardHead("เงินจาก Edity", sub: "งานที่จ้างผ่าน Edity และยอดขายของคุณบน Edity โอนในปี \(Books.be(year)) รวมรายการที่ยังรอโอน ไม่รวมในยอดด้านบน")
            if !canBePaid, payouts.contains(where: { $0.status == "pending" }) {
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
        }
    }
}
