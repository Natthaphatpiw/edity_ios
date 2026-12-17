import SwiftUI

/// One invitation to a campaign: who asks, what for, what it pays, and the two answers.
struct InviteCard: View {
    let i: CampaignInvite
    let yes: () -> Void, no: () -> Void
    @State private var open = false

    private var c: CampaignInviteCampaign { i.campaign }
    private var price: Double { i.price ?? c.budgetPerCreator }
    private var brief: StructuredBrief { StructuredBrief(c.brief) }
    private var hasMore: Bool { !c.details.isEmpty || c.evergreen || c.threeHooks || !c.agreementText.isEmpty }

    var body: some View {
        Card(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Avatar(c.brandName, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(c.brandName) ชวนเมื่อ \(Fmt.thai(i.createdAt))").font(.app(.small)).foregroundStyle(.ink2)
                    Text(c.title).font(.app(.lead, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    if !c.productName.isEmpty { Text("สินค้า: \(c.productName)").font(.app(.small)).foregroundStyle(.ink) }
                }
            }
            if price > 0 {
                Beside(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Fmt.baht(price)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink)
                    Text(i.fixedPrice ? "แบรนด์จ่ายไว้แล้ว" : i.price != nil ? "ราคาที่คุณเสนอ" : "งบต่อคน").font(.app(.small)).foregroundStyle(.ink2)
                }
                .accessibilityElement(children: .combine)
            }
            if !i.note.isEmpty { Text(i.note).font(.app(.body)).foregroundStyle(.ink).plate() }
            FactLine(Labels.jobGoal[c.goal], c.platforms.map { Labels.platforms[$0] }.joined(separator: ", "), "ส่งร่างใน \(Int(c.days)) วัน", c.sendsProduct ? "แบรนด์ส่งสินค้าให้" : nil, c.sparkAdsDays > 0 ? adRights(c.sparkAdsDays) : nil, c.threeHooks ? Wish.threeHooks : nil, c.editableHandoff ? "ขอไฟล์โปรเจกต์" : nil)
            if hasMore {
                DisclosureGroup(isExpanded: $open) {
                    VStack(alignment: .leading, spacing: 14) {
                        if brief.isEmpty, !c.details.isEmpty { Text(c.details).font(.app(.body)).foregroundStyle(.ink) }
                        BriefFacts(brief: brief, evergreen: c.evergreen, threeHooks: c.threeHooks)
                        if !c.agreementText.isEmpty { VStack(alignment: .leading, spacing: 3) { Text("ข้อตกลงเพิ่มเติมจากแบรนด์").font(.app(.small)).foregroundStyle(.ink2); Text(c.agreementText).font(.app(.body)).foregroundStyle(.ink) } }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                } label: { Text("อ่านรายละเอียดงาน").font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) }
                .tint(.skyDeep)
            }
            answers
        }
    }

    @ViewBuilder private var answers: some View {
        if i.status == .invited {
            Beside(spacing: 10) { Button("ไม่สะดวก", action: no).buttonStyle(.lineLarge); Button("สนใจรับงาน", action: yes).buttonStyle(.inkLarge) }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Tag(i.status == .applied ? "ตอบรับแล้ว รอแบรนด์ตกลงจ้าง" : Labels.campaignMemberStatus[i.status], i.status == .applied ? .sky : .plain)
                if i.status == .applied { Button("เปลี่ยนใจ ไม่รับ", action: no).buttonStyle(.lineSmall) }
                if i.status == .declined { Button("เปลี่ยนใจ สนใจรับ", action: yes).buttonStyle(.lineSmall) }
            }
        }
    }
}

/// yes with a price, or no with a word about why
struct InviteAnswer: View {
    let i: CampaignInvite
    let accept: Bool
    let send: (JSONValue) async throws -> Void
    @State private var price: Double
    @State private var message = ""
    @State private var bad: String?
    @State private var fees = Fees.shared
    @Environment(\.dismiss) private var dismiss

    init(i: CampaignInvite, accept: Bool, send: @escaping (JSONValue) async throws -> Void) { self.i = i; self.accept = accept; self.send = send; _price = State(initialValue: i.price ?? i.campaign.budgetPerCreator) }

    private var c: CampaignInviteCampaign { i.campaign }
    private var barter: Bool { c.goal == .barter && price == 0 }
    private var rate: Double { Session.shared.isPro ? fees.now.creatorProPct : fees.now.creatorPct }
    private var net: Double { price - (price * rate / 100).rounded() + (c.editableHandoff ? fees.now.editableHandoffCreatorThb : 0) }

    var body: some View {
        Panel(accept ? "ตอบรับคำชวน" : "ตอบว่าไม่สะดวก", accept ? "\(c.brandName): \(c.title)" : "บอกเหตุผลสั้น ๆ ได้ แบรนด์จะได้ชวนใหม่คราวหน้า") {
            if accept {
                if i.fixedPrice { Text("ค่าจ้าง \(Fmt.baht(c.budgetPerCreator)) แบรนด์จ่ายไว้ล่วงหน้าแล้ว").font(.app(.body, .medium)).foregroundStyle(.ink).plate() } else {
                    VStack(alignment: .leading, spacing: 6) {
                        NumberInput("ราคาของคุณ", value: $price, unit: "บาท", help: c.budgetPerCreator > 0 ? "แบรนด์ตั้งงบไว้ \(Fmt.baht(c.budgetPerCreator)) ต่อคน เสนอต่างจากนี้ได้" : nil)
                        if !barter, price > 0, price < 100 { Text("ราคาอย่างน้อย ฿100").font(.app(.small)).foregroundStyle(.bad) }
                    }
                }
                if price >= 100 {
                    VStack(alignment: .leading, spacing: 0) {
                        Pair("คุณจะได้รับ", Fmt.baht(net), strong: true)
                        Text("หลังหักค่าบริการ \(pct(rate))" + (c.editableHandoff ? " รวมค่าไฟล์โปรเจกต์ \(Fmt.baht(fees.now.editableHandoffCreatorThb))" : "")).font(.app(.small)).foregroundStyle(.ink2)
                    }
                }
            }
            TextInput("ข้อความถึงแบรนด์ (ไม่บังคับ)", text: $message, prompt: accept ? "จะเปิดคลิปแบบไหน ถ่ายได้ช่วงไหน" : "", lines: 3...8, limit: 1000)
            if accept { Text("ยังไม่ใช่การเริ่มงาน แบรนด์ตกลงจ้างและเงินเข้า Safe Pay แล้วงานจะขึ้นใน “งานที่กำลังทำ”").font(.app(.small)).foregroundStyle(.ink2) }
            if let bad { Note(bad, .bad) }
            ActionButton(accept ? "ส่งให้แบรนด์" : "ตอบแบรนด์", busy: "กำลังส่ง") {
                var b: [String: JSONValue] = ["accept": .bool(accept), "message": .string(message.trimmingCharacters(in: .whitespacesAndNewlines))]
                if accept, price > 0 { b["price"] = .number(price) }
                do { try await send(.object(b)); dismiss() } catch { bad = error.thai; Haptic.failed() }
            }
            .disabled(accept && !barter && price < 100)
        }
    }
}
