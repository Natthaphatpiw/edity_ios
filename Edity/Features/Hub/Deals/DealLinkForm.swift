import SwiftUI

/// A job agreed outside Edity, turned into a link the client can read, accept and pay.
struct DealLinkForm: View {
    struct Answer: Decodable { let deal: DealInvite }
    let created: (DealInvite) -> Void

    private enum Spot: Hashable { case title, price, items }
    @State private var client = ""
    @State private var title = ""
    @State private var price = 0.0
    @State private var days = 7.0
    @State private var revisions = 2.0
    @State private var items = ["คลิปแนวตั้ง 1 คลิป"]
    @State private var note = ""
    @State private var terms = ""
    @State private var ads = 0.0
    @State private var handoff = false
    @State private var sendsProduct = false
    @State private var tried = false
    @State private var trouble: String?
    @State private var needsProfile = false
    @State private var made: DealInvite?
    @State private var fees = Fees.shared
    @State private var spot: Spot?
    @Environment(\.dismiss) private var dismiss

    private func tidy(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var lines: [String] { items.map(tidy).filter { !$0.isEmpty } }
    private var badTitle: String? { tidy(title).count < 4 ? "ใส่ชื่องานอย่างน้อย 4 ตัวอักษร" : nil }
    private var badPrice: String? { price < 300 || price > 1_000_000 ? "ราคาต้องอยู่ระหว่าง ฿300 ถึง ฿1,000,000" : nil }
    private var badItems: String? { lines.isEmpty ? "ใส่อย่างน้อย 1 ข้อ" : nil }
    private var changed: Bool { !title.isEmpty || !client.isEmpty || price > 0 || !note.isEmpty || !terms.isEmpty }

    var body: some View {
        if let made { ready(made) } else { form }
    }

    private func ready(_ d: DealInvite) -> some View {
        Screen("ลิงก์พร้อมส่งให้ลูกค้า", closes: true) {
            Card {
                Text(d.title).font(.app(.heading, .semibold)).foregroundStyle(.ink)
                Text(d.address.absoluteString).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled).plate()
                Text("ใช้ได้ถึง \(Fmt.thai(d.expiresAt)) ใครมีลิงก์นี้เปิดอ่านได้ คนแรกที่กดรับจะเป็นผู้จ้าง").font(.app(.small)).foregroundStyle(.ink2)
                Flow(spacing: 8) {
                    Button("คัดลอกลิงก์") { copy(d.address.absoluteString) }.buttonStyle(.line)
                    Button("คัดลอกพร้อมข้อความ") { copy(d.message, "คัดลอกแล้ว") }.buttonStyle(.line)
                }
            }
            Text("ลูกค้ากดรับและชำระเงินแล้ว งานจะขึ้นใน “งานที่กำลังทำ” เริ่มถ่ายหลังเงินเข้า Safe Pay เท่านั้น").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
        } bottom: { ShareLink(item: d.message) { Text("ส่งให้ลูกค้า") }.buttonStyle(.inkLarge) }
    }

    private var form: some View {
        ScrollViewReader { scroll in
            Screen("ลิงก์งานให้ลูกค้าของคุณ", closes: true) {
                Text("คุยงานกันที่อื่นแล้ว ให้ลูกค้าอ่านข้อตกลง กดรับ และจ่ายผ่าน Safe Pay ในลิงก์เดียว").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
                FormCard("งานและราคา") {
                    TextInput("ชื่อแบรนด์หรือลูกค้า (ไม่บังคับ)", text: $client, limit: 80).textContentType(.organizationName)
                    TextInput("งานอะไร", text: $title, prompt: "เช่น รีวิวครีมกันแดดลง TikTok", error: tried ? badTitle : nil, limit: 100).id(Spot.title)
                    VStack(alignment: .leading, spacing: 6) {
                        NumberInput("ราคา", value: $price, unit: "บาท")
                        if tried, let badPrice { Text(badPrice).font(.app(.small)).foregroundStyle(.bad) }
                    }
                    .id(Spot.price)
                    if price >= 300 { money }
                    HStack(alignment: .top, spacing: 12) {
                        NumberInput("ส่งร่างแรกใน", value: Binding { days } set: { days = min(90, $0) }, unit: "วัน")
                        NumberInput("แก้ได้", value: Binding { revisions } set: { revisions = min(10, $0) }, unit: "ครั้ง")
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        LinesInput("สิ่งที่จะส่ง", lines: $items, prompt: "เช่น คลิปแนวตั้ง 1 คลิป", help: "ไม่เกิน 8 ข้อ")
                        if tried, let badItems { Text(badItems).font(.app(.small)).foregroundStyle(.bad) }
                    }
                    .id(Spot.items)
                }
                FormCard("เงื่อนไข") {
                    AdRightsPicker(days: $ads)
                    SwitchRow("ลูกค้าส่งสินค้าให้", sub: "กำหนดส่งจะเริ่มนับตอนคุณกดว่าได้รับของ", on: $sendsProduct)
                    SwitchRow("ขายไฟล์โปรเจกต์ด้วย +\(Fmt.baht(fees.now.editableHandoffThb))", sub: "ลูกค้าแก้ข้อความหรือราคาในคลิปเองได้ คุณได้รับเพิ่ม \(Fmt.baht(fees.now.editableHandoffCreatorThb))", on: $handoff)
                }
                FormCard("ที่คุยกันไว้") {
                    TextInput("รายละเอียดที่คุยกันไว้ (ไม่บังคับ)", text: $note, lines: 3...10, limit: 1000)
                    TextInput("ข้อตกลงเพิ่มเติม (ไม่บังคับ)", text: $terms, help: "Edity ใส่ข้อตกลงมาตรฐาน 5 ข้อให้แล้ว ใส่เฉพาะที่ต่างออกไป", lines: 2...10, limit: 2000)
                }
                if let trouble {
                    Note(trouble, .bad)
                    if needsProfile { Button("ไปสร้างโปรไฟล์") { afterClosing({ dismiss() }) { Router.shared.go(.hubProfile) } }.buttonStyle(.line) }
                }
            } bottom: { ActionButton("สร้างลิงก์", busy: "กำลังสร้าง") { try await make() } }
            .onChange(of: spot) { _, s in if let s { withAnimation(.move) { scroll.scrollTo(s, anchor: .center) }; spot = nil } }
        }
        .interactiveDismissDisabled(changed)
        .task { await fees.load() }
    }

    private var money: some View {
        let v = fees.now, fee = (price * v.byocPct / 100).rounded()
        return VStack(alignment: .leading, spacing: 2) {
            Pair("ลูกค้าจ่าย", Fmt.baht(price + (handoff ? v.editableHandoffThb : 0)))
            Pair("คุณได้รับ", Fmt.baht(price - fee + (handoff ? v.editableHandoffCreatorThb : 0)), strong: true)
            Text("หักค่าบริการ \(pct(v.byocPct)) เพราะเป็นลูกค้าที่คุณพามาเอง ถ้าเคยจ้างกันบน Edity มาก่อน จะคิดค่าบริการปกติ \(pct(v.creatorPct)) หรือ \(pct(v.creatorProPct)) สำหรับ Pro").font(.app(.small)).foregroundStyle(.ink2)
        }
        .plate()
    }

    private func make() async throws {
        tried = true
        if let s: Spot = badTitle != nil ? .title : badPrice != nil ? .price : badItems != nil ? .items : nil { spot = s; return Haptic.failed() }
        trouble = nil; needsProfile = false
        do {
            let a: Answer = try await API.send("POST", "/v1/market/deals", JSONValue.object([
                "clientName": .string(tidy(client)), "title": .string(tidy(title)), "price": .number(price), "days": .number(days > 0 ? days : 7), "revisions": .number(revisions), "deliverables": .list(lines.map { .string($0) }),
                "note": .string(tidy(note)), "termsText": .string(tidy(terms)), "sparkAdsDays": .number(ads), "editableHandoff": .bool(handoff), "sendsProduct": .bool(sendsProduct),
            ]))
            Haptic.done()
            created(a.deal)
            withAnimation(.move) { made = a.deal }
        } catch { needsProfile = error.api?.code == "profile"; trouble = error.thai; Haptic.failed() }
    }
}
