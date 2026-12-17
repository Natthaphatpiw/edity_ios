import SwiftUI

/// What a creator's own client sees behind the link they were sent: the offer, the price, the terms, and one button to take it.
struct DealScreen: View {
    let token: String
    @State private var page: Loader<DealPage>
    @State private var session = Session.shared

    init(token: String) { self.token = token; _page = State(initialValue: Loader { try await API.get("/v1/market/deals/\(token)") }) }

    var body: some View {
        Screen("ข้อเสนองาน", refresh: { await page.load() }) {
            if let d = page.value { content(d) }
            else if case .failed(let text) = page.phase { Card { EmptyNote(.deal, "เปิดข้อเสนองานนี้ไม่ได้", "\(text) ตรวจว่าลิงก์ครบทั้งบรรทัด หรือขอลิงก์ใหม่จากครีเอเตอร์", button: "ลองใหม่") { Task { await page.load() } } } }
            else { CardBones(count: 3, height: 190) }
        } bottom: {
            if let d = page.value, d.open {
                if session.signedIn { ActionButton("รับข้อเสนอนี้ ไปชำระเงิน", busy: "กำลังเปิดงาน") { try await accept() } }
                else { Button("เข้าสู่ระบบเพื่อรับข้อเสนอ") { Router.shared.signIn() }.buttonStyle(.inkLarge) }
            }
        }
        // the fee and the order behind it depend on who is looking
        .task(id: session.user?.id) { guard session.ready else { return }; await Fees.shared.load(); await page.load() }
        .onChange(of: session.ready) { _, now in if now, page.value == nil { Task { await page.load() } } }
    }

    private func accept() async throws {
        let r: OrderRoom = try await API.send("POST", "/v1/market/deals/\(token)/accept")
        // the offer is a job now: back from it leads to the list, not to the offer
        Router.shared.back()
        Router.shared.go(.order(r.order.id))
    }

    @ViewBuilder private func content(_ d: DealPage) -> some View {
        let deal = d.deal
        VStack(alignment: .leading, spacing: 2) {
            if !deal.clientName.isEmpty { Text("ข้อเสนองานถึง \(deal.clientName)").font(.app(.body)).foregroundStyle(.n700) }
            Text(deal.title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
        }
        .padding(.horizontal, 4)
        if let c = deal.creator { person(c, note: deal.note) }
        DealPrice(d: d, token: token)
        Card {
            CardHead("สิ่งที่คุณจะได้")
            Points(deal.deliverables + (deal.editableHandoff ? ["ไฟล์โปรเจกต์ที่เปิดแก้ข้อความหรือราคาเองได้ใน Edity"] : []))
        }
        Card(spacing: 14) {
            CardHead("ข้อตกลง")
            term("ส่งร่างแรก", "ภายใน \(Int(deal.days)) วัน " + (deal.sendsProduct ? "นับจากวันที่ครีเอเตอร์ได้รับสินค้าจากคุณ" : "นับจากวันที่ชำระเงิน"))
            term("ขอแก้", deal.revisions > 0 ? "ได้ \(Int(deal.revisions)) ครั้ง" : "ไม่รวมรอบแก้")
            term("ยิงแอด", adRights(deal.sparkAdsDays))
            term("การจ่ายเงิน", "เงินพักไว้ที่ Edity ครีเอเตอร์ได้รับเมื่องานเสร็จ ถ้าคุณไม่ตอบภายใน \(Int(Fees.shared.now.autoApproveHours)) ชั่วโมงหลังส่งงาน ถือว่าอนุมัติ")
            if !deal.termsText.isEmpty { term("เพิ่มเติม", deal.termsText) }
        }
    }

    private func person(_ c: CreatorCard, note: String) -> some View {
        Card {
            Button { Router.shared.go(.creator(c.handle)) } label: {
                HStack(spacing: 14) {
                    Avatar(c.name, image: c.avatar, size: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        PersonName(c.name, verified: c.verified, demo: c.demo, step: .lead)
                        if let p = c.platforms.top { HStack(spacing: 6) { PlatformMark(p.platform, 16); Text("\(Labels.platforms[p.platform]) \(Fmt.count(p.followers)) ผู้ติดตาม").font(.app(.small)).foregroundStyle(.ink2) } }
                        Rating(c.rating, c.reviewCount)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(RowPress())
            if !note.isEmpty { Text(note).font(.app(.body)).foregroundStyle(.ink).plate() }
        }
    }
    private func term(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(k).font(.app(.small)).foregroundStyle(.ink2); Text(v).font(.app(.body)).foregroundStyle(.ink) }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
}

struct DealPage: Decodable {
    var deal: DealInvite
    var mine: Bool
    var buyerFee: Double
    var total: Double
    var open: Bool { deal.status == "open" && !mine }
}

/// what it comes to; or why there is nothing to take here, and where to go instead
private struct DealPrice: View {
    let d: DealPage
    let token: String
    @State private var session = Session.shared
    @State private var fees = Fees.shared

    var body: some View {
        let deal = d.deal
        Card(.sky, spacing: 4) {
            Text("รวมที่ต้องชำระ").font(.app(.small, .medium)).foregroundStyle(.n700)
            Text(Fmt.baht(d.total)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink).padding(.bottom, 4)
            Pair("ราคางาน", Fmt.baht(deal.price))
            if deal.editableHandoff { Pair("ไฟล์โปรเจกต์", Fmt.baht(fees.now.editableHandoffThb)) }
            Pair("ค่าบริการ", d.buyerFee > 0 ? Fmt.baht(d.buyerFee) : "ไม่มี")
            VStack(alignment: .leading, spacing: 12) {
                if d.open {
                    Text((session.signedIn ? "ยังไม่ตัดเงินตอนนี้ หน้าถัดไปมีข้อตกลงให้อ่านอีกครั้งก่อนชำระ" : "ใช้บัญชี Google หรืออีเมลได้ เข้าแล้วจะกลับมาที่หน้านี้") + " ลิงก์ใช้ได้ถึง \(Fmt.thai(deal.expiresAt))").font(.app(.small)).foregroundStyle(.n700)
                } else { closed(deal) }
                HStack(alignment: .top, spacing: 10) { Duo(.shield, 22); Text("ชำระเงิน ดูร่าง ขอแก้ และคุยกับครีเอเตอร์ในหน้าเดียวหลังกดรับ").font(.app(.small)).foregroundStyle(.n700) }
            }
            .padding(.top, 8)
        }
    }

    @ViewBuilder private func closed(_ deal: DealInvite) -> some View {
        if deal.status == "accepted" {
            if let id = deal.orderId, !id.isEmpty { Button("เปิดงานนี้") { Router.shared.go(.order(id)) }.buttonStyle(.inkLarge) }
            else {
                Text("ข้อเสนอนี้มีคนกดรับแล้ว" + (session.signedIn ? "" : " ถ้าเป็นคุณ เข้าสู่ระบบด้วยบัญชีเดิมเพื่อเปิดงาน")).font(.app(.body)).foregroundStyle(.ink)
                if !session.signedIn { Button("เข้าสู่ระบบ") { Router.shared.signIn() }.buttonStyle(.lineLarge) }
            }
        } else if deal.status == "cancelled" { Text("ลิงก์นี้ปิดไปแล้ว ขอลิงก์ใหม่จาก \(deal.creator?.name ?? "ครีเอเตอร์") ได้").font(.app(.body)).foregroundStyle(.ink) }
        else {
            let url = siteLink("/deal/\(token)")
            Text("นี่คือหน้าที่ลูกค้าจะเห็น ส่งลิงก์นี้ให้เขากดรับ").font(.app(.body)).foregroundStyle(.ink)
            Beside(spacing: 8) {
                ShareLink(item: url) { Label("ส่งลิงก์", systemImage: "square.and.arrow.up") }.buttonStyle(.ink)
                Button("คัดลอกลิงก์", systemImage: "doc.on.doc") { copy(url.absoluteString) }.buttonStyle(.line)
            }
        }
    }
}
