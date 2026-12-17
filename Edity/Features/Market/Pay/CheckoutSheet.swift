import SwiftUI

/// Paying for one thing with PromptPay, whatever it is: an order, a plan, a pack, a boost.
struct CheckoutSheet: View {
    let kind: PaymentKind
    let itemId: String
    var body: some View { CheckoutPanel(kind: kind, itemId: itemId) }
}

struct CheckoutPanel: View {
    let kind: PaymentKind
    let itemId: String
    /// back to the choice of packs, when the payment was opened from one
    var back: (() -> Void)?
    @State private var pay = Checkout()
    @State private var catalog = Loader<PaymentCatalog> { try await API.get("/v1/payments/catalog") }
    @State private var session = Session.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        switch pay.payment?.status {
        case .some(.paid): Panel("รับเงินแล้ว") { PaidNote(payment: pay.payment!, user: session.user); Button("ทำงานต่อ") { dismiss() }.buttonStyle(.inkLarge) }
        case .some(.review): Panel("ได้รับสลิปแล้ว รอทีมงานตรวจ") { waiting(pay.payment!) }.task { await pay.watch() }
        default: Panel(title, pay.payment?.mode == .closed ? nil : pay.payment?.label) { steps }
        }
    }

    private var title: String {
        switch kind { case .credits: "เติมเครดิต"; case .order: "ชำระเงินเข้า Safe Pay"; case .jobFeatured: "ดันประกาศขึ้นบนสุด"; default: "ชำระเงิน" }
    }

    @ViewBuilder private var steps: some View {
        if !session.signedIn {
            Button("เข้าสู่ระบบก่อนชำระเงิน") { let k = kind, i = itemId; Router.shared.signIn { Router.shared.sheet = .checkout(k, itemId: i) } }.buttonStyle(.inkLarge)
        } else if !AppConfig.shared.payments || (kind.isDigital && !AppConfig.shared.digitalSales) {
            Text("ตอนนี้ยังซื้อรายการนี้ในแอปไม่ได้ งานที่ทำค้างไว้ยังอยู่ครบ").foregroundStyle(.ink2)
            Button("ปิด") { dismiss() }.buttonStyle(.lineLarge)
        } else {
            Load(catalog) { c in
                if c.mode == .closed {
                    VStack(spacing: 16) {
                        Text("ตอนนี้ Edity ยังไม่เปิดรับชำระเงิน เปิดเมื่อไรปุ่มนี้จะใช้ได้ทันที งานที่ทำค้างไว้ยังอยู่ครบ").foregroundStyle(.ink2)
                        Button("ปิด") { dismiss() }.buttonStyle(.lineLarge)
                    }
                } else { open(c).task { if pay.payment == nil { await pay.open(kind, itemId) } } }
            } skeleton: { QRBone() }
            if let back { Button("เลือกแพ็กอื่น", action: back).buttonStyle(.lineLarge).disabled(pay.sending) }
        }
    }

    @ViewBuilder private func open(_ c: PaymentCatalog) -> some View {
        if let p = pay.payment {
            if p.mode == .test { TestPay(pay: pay, payment: p) } else { PromptPay(pay: pay, payment: p, taxInvoice: c.taxInvoice) { Task { await pay.open(kind, itemId) } } }
        } else if let t = pay.trouble { Trouble(text: t) { Task { await pay.open(kind, itemId) } } }
        else { QRBone() }
    }

    @ViewBuilder private func waiting(_ p: PaymentOrder) -> some View {
        HStack(alignment: .top, spacing: 14) {
            IconTile(.clock)
            Text("\(p.label) \(Fmt.baht(p.amountThb)) ปิดหน้าต่างนี้ได้เลย ตรวจแล้วระบบเพิ่มให้เอง").foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(.app(.body))
        Button("ปิด") { dismiss() }.buttonStyle(.inkLarge)
    }
}

extension PaymentKind {
    /// what the stores call digital goods; work by a person on an order is not
    var isDigital: Bool { ![PaymentKind.order, .campaign, .ugcPack].contains(self) }
}

private struct PaidNote: View {
    let payment: PaymentOrder
    let user: User?
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            IconTile(.receipt)
            VStack(alignment: .leading, spacing: 2) {
                Text(payment.label).font(.app(.body, .medium))
                Text(Fmt.baht(payment.amountThb)).oneLine().font(.app(.heading, .semibold)).monospacedDigit()
                if payment.creditsGrant > 0 { Text("ได้ \(Fmt.number(payment.creditsGrant)) เครดิต" + (user.map { " ตอนนี้มี \(Fmt.number(max(0, $0.credits))) เครดิต" } ?? "")).font(.app(.small)).foregroundStyle(.ink2) }
            }
            .foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

/// a server used for trying the app: one button counts as paid
private struct TestPay: View {
    let pay: Checkout
    let payment: PaymentOrder
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(Fmt.baht(payment.amountThb)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink)
                Note("โหมดทดสอบ ไม่มีการเก็บเงินจริง", .warn)
            }
            if let t = pay.trouble { Note(t, .bad) }
            ActionButton("ทดลองว่าจ่ายแล้ว", busy: "กำลังบันทึก") { await pay.pretend() }
        }
    }
}

struct QRBone: View {
    var body: some View { VStack(spacing: 16) { Bone(height: 240, radius: 18); Bone(height: 56, radius: 28) } }
}
