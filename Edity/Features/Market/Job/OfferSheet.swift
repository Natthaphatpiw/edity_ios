import SwiftUI

/// A creator's offer for a post. Their profile goes with it, so a price and a date are enough; words are welcome, and the AI
/// can write a first draft of them.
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
    private static let minPrice = 100.0
    @State private var asked = false

    init(job: JobPost, sent: @escaping () async -> Void) {
        self.job = job; self.sent = sent
        _price = State(initialValue: job.fixedPrice ?? (job.dealType == .barter && job.budgetMax <= 0 ? 0 : job.budgetMin > 0 ? job.budgetMin : job.budgetMax))
    }

    private var problem: String? { price >= Self.minPrice || (job.dealType == .barter && price == 0) ? nil : "ราคาอย่างน้อย \(Fmt.baht(Self.minPrice))" }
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
            if let me = session.creator { AttachedProfile(me: me) }
            Beside(alignment: .top, spacing: 12) {
                if let f = job.fixedPrice { Field("ค่าจ้าง") { Text(Fmt.baht(f)).oneLine().font(.app(.heading, .semibold)).monospacedDigit().foregroundStyle(.ink).frame(minHeight: 52) } }
                else { NumberInput("ราคาที่เสนอ", value: $price, unit: "บาท", error: asked ? problem : nil) { problem } }
                StepInput("ส่งร่างใน", value: $days, in: 1...90, unit: "วัน")
            }
            TextInput("ข้อความถึงแบรนด์ (ไม่บังคับ)", text: $message, prompt: "เคยรีวิวสินค้าคล้ายกัน ช่องของฉันคนดูส่วนใหญ่เป็นใคร จะถ่ายแบบไหน", help: "คนดูของคุณเป็นใคร และจะเปิดคลิปแบบไหน", lines: 4...12, limit: 2000)
            VStack(alignment: .leading, spacing: 6) {
                ActionButton("ให้ AI ร่างให้", busy: "กำลังเขียน", style: .line) { try await withCredits($topUp) { try await coach() } }
                Text("AI อ่านประกาศกับโปรไฟล์ของคุณ ใช้เครดิตตามจริง แล้วคุณแก้ก่อนส่งได้").font(.app(.small)).foregroundStyle(.ink2)
            }
            if let c = coached { advice(c) }
            if job.fixedPrice != nil { Text("แบรนด์จ่ายล่วงหน้าไว้แล้ว ค่าจ้างเท่ากันทุกคน ถ้าแบรนด์รับข้อเสนอ งานเริ่มทันที").font(.app(.small)).foregroundStyle(.ink2) }
            if problem == nil, price > 0 {
                VStack(alignment: .leading, spacing: 2) {
                    Pair("คุณจะได้รับ", Fmt.baht(net), strong: true)
                    Text("หลังหักค่าบริการ \(pct(feePct))" + (job.editableHandoff ?? false ? " รวมค่าไฟล์โปรเจกต์ \(Fmt.baht(fees.now.editableHandoffCreatorThb))" : "")).font(.app(.small)).foregroundStyle(.ink2)
                }
                .plate()
            }
            ActionButton("ส่งข้อเสนอ", busy: "กำลังส่ง") {
                asked = true
                guard problem == nil else { Haptic.failed(); throw Unready() }
                try await submit()
            }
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

/// what the employer opens beside the price: the creator's own profile
private struct AttachedProfile: View {
    let me: CreatorProfile
    var body: some View {
        let reach = me.platforms.top?.followers ?? 0
        HStack(spacing: 12) {
            Avatar(me.name, image: me.avatar)
            VStack(alignment: .leading, spacing: 1) {
                PersonName(me.name, verified: me.verified)
                FactLine(reach > 0 ? "ผู้ติดตาม \(Fmt.count(reach))" : nil, me.completedOrders > 0 ? "ส่งงานแล้ว \(Int(me.completedOrders))" : nil, "แนบโปรไฟล์ให้แล้ว")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .plate()
    }
}
