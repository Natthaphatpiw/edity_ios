import SwiftUI

/// Work that came to the creator: invitations that wait for an answer, the orders in progress,
/// then the links the creator made for clients of their own.
struct DealsScreen: View {
    private struct Answered: Decodable { var status: CampaignMemberStatus = ""; var price: Double? }
    private enum Ask: Identifiable {
        case yes(CampaignInvite), no(CampaignInvite), new, cancel(DealInvite)
        var id: String { switch self { case .yes(let i): "y" + i.id; case .no(let i): "n" + i.id; case .new: "new"; case .cancel(let d): "c" + d.id } }
    }

    @State private var invites = Pages<InvitesPage>("/v1/hub/invites", ["unhired": "1"], size: 10)
    // the same account can also hire other creators; those orders live in the employer's area
    @State private var active = Pages<OrdersPage>("/v1/market/orders", ["side": "creator", "state": "open"], size: 10)
    @State private var done = Pages<OrdersPage>("/v1/market/orders", ["side": "creator", "state": "finished"], size: 10)
    @State private var links = Pages<Paged<DealInvite>>("/v1/market/deals")
    @State private var fees = Fees.shared
    @State private var ask: Ask?
    @State private var finished = false

    private var waiting: Int { Int(invites.value?.waiting ?? 0) }

    var body: some View {
        Screen("งานที่แบรนด์ส่งมา", spacing: 24, refresh: { await reload() }) {
            part("คำชวนจากแบรนด์", waiting) {
                Load(invites) { page in
                    if page.items.isEmpty {
                        Card { EmptyNote(.deal, "ยังไม่มีคำชวน", "แบรนด์ชวนจากโปรไฟล์ของคุณ ระหว่างนี้ยื่นข้อเสนอในประกาศที่เปิดรับอยู่ได้", button: "ดูงานที่เปิดรับ") { Router.shared.workSide = .take; Router.shared.go(to: .work) } }
                    } else { ForEach(page.items) { i in InviteCard(i: i, yes: { ask = .yes(i) }, no: { ask = .no(i) }) }; MoreRows(invites, taps: true) }
                } skeleton: { Card { RowSkeleton(rows: 2) } }
            }
            part("งานที่กำลังทำ", active.total) { Card { Load(active, rows: 3) { work($0.items) }; Load(done) { over($0.items) } skeleton: { Color.clear.frame(height: 1) } } }
            part("ลิงก์งานของลูกค้าที่คุณหามาเอง", links.total) {
                Card {
                    Text("ลูกค้าจ่ายเข้า Safe Pay ก่อนคุณเริ่มงาน หักค่าบริการ \(pct(fees.now.byocPct)) ลูกค้าไม่เสียค่าบริการเพิ่ม ถ้าเคยจ้างกันบน Edity มาก่อน คิดค่าบริการตามปกติ").font(.app(.small)).foregroundStyle(.ink2)
                    Load(links, rows: 2) { page in
                        if page.items.isEmpty { EmptyNote(.link, "ยังไม่มีลิงก์", "ตกลงราคากับลูกค้าใน LINE หรือ DM แล้ว สร้างลิงก์ให้เขากดรับและจ่ายได้เลย", button: "สร้างลิงก์แรก") { ask = .new } }
                        else { Rows(page.items) { d in DealLinkRow(d: d) { ask = .cancel(d) } }; MoreRows(links) }
                    }
                }
            }
        } trailing: {
            RoundButton("plus", "สร้างลิงก์ให้ลูกค้า", ink: waiting == 0) { ask = .new }
        }
        .sheet(item: $ask) { a in
            switch a {
            case .yes(let i): InviteAnswer(i: i, accept: true, send: { try await answer(i, $0) })
            case .no(let i): InviteAnswer(i: i, accept: false, send: { try await answer(i, $0) })
            case .new: DealLinkForm { d in links.change { $0.insert(d, at: 0) } }.inSheet()
            case .cancel(let d): AskPanel(title: "ยกเลิกลิงก์นี้", text: "ลูกค้าที่เปิดลิงก์นี้จะกดรับไม่ได้อีก และเปิดกลับมาใช้ใหม่ไม่ได้ ถ้าจะแก้ราคาหรือรายละเอียด ให้ยกเลิกแล้วสร้างลิงก์ใหม่", yes: "ยกเลิกลิงก์", no: "ยังก่อน", deletes: true) { try await cancel(d) }
            }
        }
        .task { await fees.load() }
    }

    private func part(_ title: String, _ count: Int, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) { Text(title).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader); if count > 0 { Text(Fmt.number(Double(count))).font(.app(.heading)).monospacedDigit().foregroundStyle(.ink2) } }.padding(.horizontal, 4)
            content()
        }
    }

    @ViewBuilder private func work(_ rows: [Order]) -> some View {
        if rows.isEmpty { Text("ตอนนี้ไม่มีงานค้าง").font(.app(.body)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch) } else { Rows(rows) { CreatorOrderRow(o: $0) }; MoreRows(active, taps: true) }
    }

    @ViewBuilder private func over(_ rows: [Order]) -> some View {
        if !rows.isEmpty {
            Hairline()
            DisclosureGroup(isExpanded: $finished) { Rows(rows) { CreatorOrderRow(o: $0) }; MoreRows(done, taps: true) } label: { Text("งานที่จบแล้ว \(Fmt.number(Double(done.total)))").font(.app(.body, .medium)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch) }.tint(.ink2)
        }
    }

    private func reload() async {
        async let a: Void = invites.load(), b: Void = active.load(), c: Void = done.load(), d: Void = links.load()
        _ = await (a, b, c, d)
    }

    private func answer(_ i: CampaignInvite, _ body: JSONValue) async throws {
        let r: Answered = try await API.send("POST", "/v1/hub/invites/\(i.id)", body)
        withAnimation(.move) {
            guard var page = invites.value, let at = page.items.firstIndex(where: { $0.id == i.id }) else { return }
            if page.items[at].status == .invited, r.status != .invited { page.waiting = max(0, page.waiting - 1) }
            page.items[at].status = r.status
            page.items[at].price = r.price
            invites.set(page)
        }
        Haptic.done()
        Toast.show(r.status == .declined ? "ตอบแบรนด์แล้ว" : "ส่งให้แบรนด์แล้ว")
        Task { await Waiting.shared.load(force: true) }
    }

    private func cancel(_ d: DealInvite) async throws {
        let r: DealLinkForm.Answer = try await API.send("POST", "/v1/market/deals/\(d.id)/cancel")
        withAnimation(.move) { links.change { if let at = $0.firstIndex(where: { $0.id == d.id }) { $0[at] = r.deal } } }
    }
}

/// the invitations of a creator, with how many wait for an answer
struct InvitesPage: ListPage {
    var items: [CampaignInvite] = []
    var nextCursor: String?
    var total: Double = 0, waiting: Double = 0
    enum CodingKeys: CodingKey { case items, nextCursor, total, waiting }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = c.loose(.items) ?? []
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? Double(items.count)
        waiting = c.loose(.waiting) ?? 0
    }
}
