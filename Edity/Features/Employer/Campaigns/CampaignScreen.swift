import SwiftUI

/// One campaign: what to do next on top, every creator under it, then the job post and the brief.
struct CampaignScreen: View {
    let id: String
    @State private var one: Loader<CampaignDetail>
    @State private var plans = EmployerPlans.shared
    @State private var news = CampaignNews.shared
    @State private var inviting = false
    @State private var finishing = false
    private var router: Router { .shared }

    init(id: String) {
        self.id = id
        _one = State(initialValue: Loader { try await API.get("/v1/employer/campaigns/\(id)") })
    }

    var body: some View {
        EmployerGate {
            let c = one.value?.campaign
            Screen("แคมเปญ", refresh: { await one.load() }) {
                Load(one) { content($0) } skeleton: { Card { RowSkeleton() } }
            } trailing: {
                if let c, !c.ended { RoundButton("pencil", "แก้แคมเปญ") { router.go(.campaignEdit(c.id)) } }
            } bottom: {
                if let d = one.value, !d.campaign.ended, d.campaign.jobRemoved != true { Button("ชวนครีเอเตอร์") { inviting = true }.buttonStyle(unpaid(d).isEmpty ? .inkLarge : .lineLarge) }
            }
            .task { if plans.state == nil { await plans.load() }; await Fees.shared.load() }
            .onPaid(.campaign, id) { await one.load(); Toast.show("รับชำระแล้ว ครีเอเตอร์เริ่มงานได้เลย") }
            .onDisappear { if !(router.paths[router.place] ?? []).contains(.campaign(id)) { news.said[id] = nil } }
            .sheet(isPresented: $inviting) {
                if let d = one.value { CampaignInvitePicker(campaign: d.campaign, members: d.members) { text in Toast.show(text); Task { await one.load() } } }
            }
            .confirmationDialog("จบแคมเปญนี้", isPresented: $finishing, titleVisibility: .visible) {
                Button("จบแคมเปญ") { Task { do { try await patch(["status": "completed"], "จบแคมเปญแล้ว") } catch { Problem.show(error) } } }
                Button("ยังไม่จบ", role: .cancel) {}
            } message: { Text("ประกาศจะปิดรับสมัคร และชวนหรือจ้างเพิ่มไม่ได้ งานที่จ้างไปแล้วเดินต่อจนเสร็จตามปกติ เปิดแคมเปญอีกครั้งได้ทุกเมื่อ") }
        }
    }

    /// hired, real, and not paid for yet
    private func unpaid(_ d: CampaignDetail) -> [CampaignMember] { d.members.filter { $0.order?.status == .awaitingPayment && $0.order?.stuck != true && $0.creator?.demo != true } }

    private func patch(_ body: JSONValue, _ said: String) async throws {
        try await API.tell("PATCH", "/v1/employer/campaigns/\(id)", body)
        news.said[id] = nil
        Toast.show(said)
        await one.load()
    }

    @ViewBuilder private func content(_ d: CampaignDetail) -> some View {
        let c = d.campaign, owed = unpaid(d), hired = d.members.count { $0.order != nil }
        VStack(alignment: .leading, spacing: 5) {
            Text(c.title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            FactLine(Labels.campaignGoals[c.goal], c.pay, "จ้างแล้ว \(hired) จาก \(Int(d.pack?.clipsTotal ?? c.creatorsWanted)) คน", d.pack.map { "ใช้แพ็กไป \(Int($0.clipsUsed)) จาก \(Int($0.clipsTotal)) คลิป" })
        }
        .padding(.horizontal, 4).padding(.bottom, 2)
        if let said = news.said[id] { Note(said) }
        if c.jobRemoved == true { Note("ทีม Edity นำประกาศรับสมัครของแคมเปญนี้ออกแล้ว จึงชวนหรือจ้างคนเพิ่มไม่ได้ งานที่จ่ายเงินแล้วทำต่อได้ตามเดิม", .bad) }
        if !owed.isEmpty { pay(owed.count) }
        crew(d)
        board(c)
        CampaignTerms(campaign: c)
    }

    private func pay(_ n: Int) -> some View {
        Card(.sky) {
            Text("จ้างแล้ว \(n) คน ยังไม่ได้ชำระ").font(.app(.heading, .semibold)).foregroundStyle(.ink)
            Text("งานเริ่มหลังเงินเข้า Safe Pay" + (n > 1 ? " จ่ายรวมครั้งเดียวหรือแยกทีละคนก็ได้" : "")).font(.app(.body)).foregroundStyle(.n700)
            if AppConfig.shared.payments { Button(n > 1 ? "ชำระทั้ง \(n) คน" : "ชำระเงิน") { router.sheet = .checkout(.campaign, itemId: id) }.buttonStyle(.inkLarge) }
            else { Text("ตอนนี้ยังไม่เปิดรับชำระเงิน").font(.app(.small)).foregroundStyle(.n700) }
        }
    }

    private func crew(_ d: CampaignDetail) -> some View {
        let c = d.campaign
        let ready = c.jobRemoved == true ? 0 : d.members.count { $0.status == .applied }, check = d.members.count { $0.order?.status == .draftSubmitted || $0.order?.status == .posted }
        let todo = [ready > 0 ? "\(ready) คนพร้อมรับงาน กดจ้างคนที่ใช่ได้เลย" : nil, check > 0 ? "\(check) งานรอคุณตรวจ" : nil].compactMap { $0 }
        return Card {
            if d.members.isEmpty {
                if c.ended { EmptyNote(.users, "แคมเปญนี้จบแล้วโดยไม่ได้จ้างใคร") }
                else if c.jobRemoved == true { EmptyNote(.users, "ยังไม่มีครีเอเตอร์ในแคมเปญ") }
                else { EmptyNote(.users, "ยังไม่มีครีเอเตอร์ในแคมเปญ", c.jobOpen == true ? "ประกาศเปิดรับอยู่ คนที่สนใจจะขึ้นที่นี่เอง หรือจะชวนคนที่ชอบก่อนก็ได้" : "ชวนคนที่ชอบได้ทีละหลายคน หรือเปิดรับสมัครบนบอร์ดงาน", button: "ให้ AI ช่วยหา") { router.go(.employerFind) } }
            } else {
                CardHead("ครีเอเตอร์ในแคมเปญ \(d.members.count)", sub: c.ended || todo.isEmpty ? nil : todo.joined(separator: " และ "))
                Rows(d.members) { m in CampaignMemberRow(detail: d, member: m, feePct: plans.state?.current.buyerFeePct ?? Fees.shared.now.buyerPct) { await one.load() } }.padding(.vertical, -4)
            }
        }
    }

    private func board(_ c: Campaign) -> some View {
        let open = c.jobOpen == true
        return Card {
            CardHead("รับสมัครบนบอร์ดงาน", sub: c.jobRemoved == true ? "ทีม Edity นำประกาศออกแล้ว เปิดรับสมัครไม่ได้" : open ? "เปิดรับอยู่ ครีเอเตอร์ที่ยื่นเข้ามาจะขึ้นในรายชื่อนี้เอง" : c.ended ? "ปิดรับแล้ว" : "ปิดอยู่ มีเฉพาะคนที่คุณชวน")
            Flow(spacing: 8) {
                if !c.ended, c.jobRemoved != true { ActionButton(open ? "ปิดรับสมัคร" : "เปิดรับสมัคร", style: .lineSmall) { try await patch(["publish": .bool(!open)], open ? "ปิดรับสมัครแล้ว" : "เปิดรับสมัครบนบอร์ดงานแล้ว") } }
                if let job = c.jobId { Button("ดูประกาศ") { router.go(.job(job)) }.buttonStyle(.lineSmall) }
                if c.ended { ActionButton("เปิดแคมเปญอีกครั้ง", style: .lineSmall) { try await patch(["status": "active"], "เปิดแคมเปญอีกครั้งแล้ว") } }
                else { Button("จบแคมเปญ") { finishing = true }.buttonStyle(.lineSmall) }
            }
        }
    }
}

/// the brief and the terms everyone in the campaign works by
private struct CampaignTerms: View {
    let campaign: Campaign
    private struct Line: Identifiable { let id: String; let text: String }

    var body: some View {
        let c = campaign, b = StructuredBrief(c.brief)
        let more = [c.threeHooks ? "เปิดคลิป 3 แบบ" : nil, c.evergreen ? "พูดแบบใช้ได้นาน" : nil, c.editableHandoff ? "ไฟล์โปรเจกต์ไปแก้ต่อ" : nil].compactMap { $0 }
        let lines = [
            Line(id: "สินค้า", text: b.product.isEmpty ? c.productName : b.product),
            Line(id: "จุดขายที่ต้องพูด", text: b.sellingPoints.joined(separator: "\n")),
            Line(id: "ห้ามใช้คำเหล่านี้", text: b.bannedClaims.joined(separator: "\n")),
            Line(id: "ต้องเห็นในคลิป", text: b.mustShow),
            Line(id: "ความยาว", text: b.lengthSec > 0 ? "ประมาณ \(b.lengthSec) วินาที" : ""),
            Line(id: "สิทธิ์ยิงแอด", text: adDaysLabel(c.sparkAdsDays)),
            Line(id: "ขอเพิ่ม", text: more.joined(separator: ", ")),
            Line(id: "ร่างแรก", text: "ภายใน \(Int(c.days)) วัน"),
            Line(id: "ข้อตกลงเพิ่มเติม", text: c.agreementText),
            Line(id: "รายละเอียดอื่น", text: b.extra),
        ].filter { !$0.text.isEmpty }
        Card {
            CardHead("บรีฟและเงื่อนไข", sub: b.isEmpty ? "ยังไม่ได้เขียนบรีฟ กดแก้แคมเปญเพื่อเติม ครีเอเตอร์จะได้รู้ว่าต้องทำอะไร" : nil)
            Rows(lines) { l in
                VStack(alignment: .leading, spacing: 2) { Text(l.id).font(.app(.small)).foregroundStyle(.ink2); Text(l.text).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled) }
                    .padding(.vertical, 11).frame(maxWidth: .infinity, alignment: .leading)
            }
            Text("สร้างเมื่อ \(Fmt.thai(c.createdAt))").font(.app(.small)).foregroundStyle(.ink2)
        }
    }
}
