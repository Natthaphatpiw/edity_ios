import SwiftUI

/// Hiring makes the order: with a pack it starts at once, otherwise it waits for the payment.
struct HirePanel: View {
    let detail: CampaignDetail
    let member: CampaignMember
    let name: String
    let feePct: Double
    let done: () async -> Void
    @State private var trouble: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let c = detail.campaign, price = member.price ?? c.budgetPerCreator, cost = CampaignCost(price, handoff: c.editableHandoff, feePct: feePct)
        Panel("จ้าง \(name)", sub) {
            if detail.pack == nil {
                VStack(spacing: 0) {
                    Pair(member.price != nil && member.price != c.budgetPerCreator ? "ราคาที่ครีเอเตอร์เสนอ" : "ค่าจ้าง", Fmt.baht(price))
                    if cost.handoff > 0 { Pair("ไฟล์โปรเจกต์", Fmt.baht(cost.handoff)) }
                    Pair("ค่าบริการ \(pct(feePct))", Fmt.baht(cost.fee))
                    Hairline().padding(.vertical, 6)
                    Pair("ยอดที่ต้องชำระ", Fmt.baht(cost.total), strong: true)
                }
                .plate()
            }
            if let trouble { Note(trouble, .bad) }
            ActionButton("ยืนยันจ้าง", busy: "กำลังจ้าง") {
                trouble = nil
                do {
                    try await API.tell("POST", "/v1/employer/campaigns/\(c.id)/members/\(member.id)/hire")
                    dismiss()
                    Toast.show("จ้าง \(name) แล้ว")
                    await done()
                    await Waiting.shared.load(force: true)
                } catch { trouble = error.thai }
            }
            Button("ยังไม่จ้าง") { dismiss() }.buttonStyle(.lineLarge)
        }
    }

    private var sub: String {
        if let p = detail.pack { return "ใช้ 1 คลิปจากแพ็ก เหลือ \(p.left) จาก \(Int(p.clipsTotal)) คลิป งานเริ่มทันทีหลังกดจ้าง" }
        return member.creator?.demo == true ? "งานซ้อมกับครีเอเตอร์ตัวอย่าง ไม่มีเงินจริง กดซ้อมจ่ายได้ในห้องงาน" : "สร้างห้องงานให้ทันที ครีเอเตอร์เริ่มงานเมื่อคุณชำระเงินเข้า Safe Pay"
    }
}

/// The parcel of one creator; the carrier is whatever the employer used.
struct TrackingPanel: View {
    let order: CampaignMemberOrder
    let name: String
    let done: () async -> Void
    @State private var no: String
    @State private var carrier: String
    @State private var trouble: String?
    @Environment(\.dismiss) private var dismiss

    init(order: CampaignMemberOrder, name: String, done: @escaping () async -> Void) {
        self.order = order; self.name = name; self.done = done
        _no = State(initialValue: order.trackingNo); _carrier = State(initialValue: order.carrier)
    }

    var body: some View {
        Panel("เลขพัสดุสินค้า", "ส่งให้ \(name) ครีเอเตอร์เห็นเลขนี้ในห้องงาน") {
            TextInput("เลขพัสดุ", text: $no, error: trouble, limit: 60).autocorrectionDisabled().textInputAutocapitalization(.characters).onChange(of: no) { trouble = nil }
            TextInput("ส่งกับขนส่งเจ้าไหน", text: $carrier, prompt: "เช่น ไปรษณีย์ไทย", help: "ไม่บังคับ", limit: 40)
            ActionButton("บันทึก", busy: "กำลังบันทึก") {
                let n = no.trimmingCharacters(in: .whitespaces)
                guard !n.isEmpty else { trouble = "ใส่เลขพัสดุก่อนบันทึก"; return }
                do {
                    try await API.tell("POST", "/v1/market/orders/\(order.id)/actions", ["action": "set_tracking", "trackingNo": n, "carrier": carrier.trimmingCharacters(in: .whitespaces)])
                    dismiss()
                    Toast.show("บันทึกเลขพัสดุของ \(name) แล้ว")
                    await done()
                    await Waiting.shared.load(force: true)
                } catch { trouble = error.thai }
            }
        }
    }
}
