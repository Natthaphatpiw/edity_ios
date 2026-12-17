import SwiftUI

/// A creator's offer for a post: how they would make it, for how much, how soon. The AI can write a first draft they edit.
struct OfferSheet: View {
    let job: JobPost
    let sent: () async -> Void
    @State private var message = ""
    @State private var price: Double
    @State private var days = 5.0
    @State private var coached: Coached?
    /// what was typed before the AI wrote over it
    @State private var before: String?
    @State private var noProfile = false
    @State private var topUp = false
    @State private var fees = Fees.shared
    @State private var session = Session.shared
    @Environment(\.dismiss) private var dismiss

    private struct Coached: Decodable { var message: String; var sampleHook: String?; var suggestedPrice: Double?; var suggestedDays: Double? }
    private static let minMessage = 30, minPrice = 100.0

    init(job: JobPost, sent: @escaping () async -> Void) {
        self.job = job; self.sent = sent
        _price = State(initialValue: job.fixedPrice ?? (job.dealType == .barter && job.budgetMax <= 0 ? 0 : job.budgetMin > 0 ? job.budgetMin : job.budgetMax))
    }

    private var typed: Int { message.trimmingCharacters(in: .whitespacesAndNewlines).count }
    private var priceOK: Bool { price >= Self.minPrice || (job.dealType == .barter && price == 0) }
    private var feePct: Double { session.isPro ? fees.now.creatorProPct : fees.now.creatorPct }
    private var net: Double { price - (price * feePct / 100).rounded() + (job.editableHandoff ?? false ? fees.now.editableHandoffCreatorThb : 0) }

    var body: some View {
        Group { if noProfile || session.creator?.status != "published" { needProfile } else { form } }.inSheet(topUp: $topUp)
    }

    private var needProfile: some View {
        Panel("เปิดโปรไฟล์ครีเอเตอร์ก่อน แล้วค่อยยื่นข้อเสนอ", "นายจ้างจะเปิดดูช่องและผลงานของคุณก่อนตัดสินใจ") {
            Button("ไปที่โปรไฟล์ครีเอเตอร์") { dismiss(); Router.shared.go(.hubProfile) }.buttonStyle(.inkLarge)
        }
    }

    private var form: some View {
        Panel("ยื่นข้อเสนอ", job.title) {
            TextInput("จะทำงานนี้ยังไง", text: $message, prompt: "เคยรีวิวสินค้าคล้ายกัน ช่องของฉันคนดูส่วนใหญ่เป็นใคร จะถ่ายแบบไหน", help: typed > 0 && typed < Self.minMessage ? "อีก \(Self.minMessage - typed) ตัวอักษร" : "คนดูของคุณเป็นใคร และจะเปิดคลิปแบบไหน", lines: 5...12, limit: 2000)
            VStack(alignment: .leading, spacing: 6) {
                ActionButton("ให้ AI ร่างให้", busy: "กำลังเขียน", style: .line) { try await withCredits($topUp) { try await coach() } }
                Text("AI อ่านประกาศกับโปรไฟล์ของคุณ ใช้เครดิตตามจริง แล้วคุณแก้ก่อนส่งได้").font(.app(.small)).foregroundStyle(.ink2)
            }
            if let c = coached { advice(c) }
            Beside(alignment: .top, spacing: 12) {
                if let f = job.fixedPrice { Field("ค่าจ้าง") { Text(Fmt.baht(f)).oneLine().font(.app(.heading, .semibold)).monospacedDigit().foregroundStyle(.ink).frame(minHeight: 52) } }
                else { NumberInput("ราคาที่เสนอ", value: $price, unit: "บาท") }
                NumberInput("ส่งร่างใน", value: $days, unit: "วัน").onChange(of: days) { _, n in if n > 90 { days = 90 } }
            }
            if job.fixedPrice != nil { Text("แบรนด์จ่ายล่วงหน้าไว้แล้ว ค่าจ้างเท่ากันทุกคน ถ้าแบรนด์รับข้อเสนอ งานเริ่มทันที").font(.app(.small)).foregroundStyle(.ink2) }
            if !priceOK { Text("ราคาอย่างน้อย \(Fmt.baht(Self.minPrice))").font(.app(.small)).foregroundStyle(.bad) }
            else if price > 0 {
                VStack(alignment: .leading, spacing: 2) {
                    Pair("คุณจะได้รับ", Fmt.baht(net), strong: true)
                    Text("หลังหักค่าบริการ \(pct(feePct))" + (job.editableHandoff ?? false ? " รวมค่าไฟล์โปรเจกต์ \(Fmt.baht(fees.now.editableHandoffCreatorThb))" : "")).font(.app(.small)).foregroundStyle(.ink2)
                }
                .plate()
            }
            ActionButton("ส่งข้อเสนอ", busy: "กำลังส่ง") { try await submit() }.disabled(typed < Self.minMessage || !priceOK)
        }
    }

    private func advice(_ c: Coached) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if let h = c.sampleHook, !h.isEmpty { Text("ประโยคเปิดคลิปที่ลองใช้ได้").font(.app(.small, .medium)); Text("“\(h)”").font(.app(.small)).padding(.bottom, 4) }
            if job.fixedPrice == nil, let p = c.suggestedPrice?.rounded(), p >= Self.minPrice, p != price { TextLink("ใช้ราคาที่ AI แนะนำ \(Fmt.baht(p))") { price = p }.padding(.vertical, 6) }
            if let b = before { TextLink("เอาข้อความเดิมของฉันกลับมา") { message = b; before = nil }.padding(.vertical, 6) }
        }
        .foregroundStyle(.ink).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
    }

    private func coach() async throws {
        let own = message.trimmingCharacters(in: .whitespacesAndNewlines)
        // what is already typed tells the AI the angle the creator wants
        let c: Coached = try await API.send("POST", "/v1/ai-tools/proposal-coach", ["jobId": job.id, "angle": String(own.prefix(400))], timeout: 90)
        before = own.isEmpty ? nil : message
        message = c.message
        withAnimation(.move) { coached = c }
        Haptic.done()
        await session.refresh()
    }

    private func submit() async throws {
        struct Body: Encodable { let message: String; let price, days: Double }
        do {
            try await API.tell("POST", "/v1/market/jobs/\(job.id)/proposals", Body(message: message.trimmingCharacters(in: .whitespacesAndNewlines), price: price, days: min(90, max(1, days))))
            Toast.show("ส่งข้อเสนอแล้ว รอแบรนด์ตัดสินใจ")
            dismiss()
            await sent()
        } catch where error.api?.status == 403 && error.api?.code == "profile" { noProfile = true }
    }
}
