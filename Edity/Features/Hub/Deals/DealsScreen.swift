import SwiftUI

/// Work that came to the creator: invitations that wait for an answer, the orders in progress,
/// then the links the creator made for clients of their own.
struct DealsScreen: View {
    private struct Answered: Decodable { var status: CampaignMemberStatus = ""; var price: Double? }
    private enum Ask: Identifiable {
        case yes(CampaignInvite), no(CampaignInvite), new, cancel(DealInvite)
        var id: String { switch self { case .yes(let i): "y" + i.id; case .no(let i): "n" + i.id; case .new: "new"; case .cancel(let d): "c" + d.id } }
    }

    @State private var invites = Loader<[CampaignInvite]> { (try await API.get("/v1/hub/invites") as Paged<CampaignInvite>).items.filter { ($0.orderId ?? "").isEmpty } }
    // the same account can also hire other creators; those orders live in the employer's area
    @State private var orders = Loader<[Order]> { let me = Session.shared.user?.id; return (try await API.get("/v1/market/orders") as Paged<Order>).items.filter { $0.buyerId != me } }
    @State private var links = Loader<[DealInvite]> { (try await API.get("/v1/market/deals") as Paged<DealInvite>).items }
    @State private var fees = Fees.shared
    @State private var ask: Ask?
    @State private var finished = false

    private var waiting: Int { invites.value?.filter { $0.status == .invited }.count ?? 0 }

    var body: some View {
        Screen("งานที่แบรนด์ส่งมา", spacing: 24, refresh: { await reload() }) {
            part("คำชวนจากแบรนด์", waiting) {
                Load(invites) { l in
                    if l.isEmpty {
                        Card { EmptyNote(.deal, "ยังไม่มีคำชวน", "แบรนด์ชวนจากโปรไฟล์ของคุณ ระหว่างนี้ยื่นข้อเสนอในประกาศที่เปิดรับอยู่ได้", button: "ดูงานที่เปิดรับ") { Router.shared.workSide = .take; Router.shared.go(to: .work) } }
                    } else { ForEach(l) { i in InviteCard(i: i, yes: { ask = .yes(i) }, no: { ask = .no(i) }) } }
                } skeleton: { Card { RowSkeleton(rows: 2) } }
            }
            part("งานที่กำลังทำ", orders.value?.filter(\.isLive).count ?? 0) { Card { Load(orders, rows: 3) { work($0) } } }
            part("ลิงก์งานของลูกค้าที่คุณหามาเอง", 0) {
                Card {
                    Text("ลูกค้าจ่ายเข้า Safe Pay ก่อนคุณเริ่มงาน หักค่าบริการ \(pct(fees.now.byocPct)) ลูกค้าไม่เสียค่าบริการเพิ่ม ถ้าเคยจ้างกันบน Edity มาก่อน คิดค่าบริการตามปกติ").font(.app(.small)).foregroundStyle(.ink2)
                    Load(links, rows: 2) { l in
                        if l.isEmpty { EmptyNote(.link, "ยังไม่มีลิงก์", "ตกลงราคากับลูกค้าใน LINE หรือ DM แล้ว สร้างลิงก์ให้เขากดรับและจ่ายได้เลย", button: "สร้างลิงก์แรก") { ask = .new } }
                        else { Rows(l) { d in DealLinkRow(d: d) { ask = .cancel(d) } } }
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
            case .new: DealLinkForm { d in links.set([d] + (links.value ?? [])) }.inSheet()
            case .cancel(let d): AskPanel(title: "ยกเลิกลิงก์นี้", text: "ลูกค้าที่เปิดลิงก์นี้จะกดรับไม่ได้อีก และเปิดกลับมาใช้ใหม่ไม่ได้ ถ้าจะแก้ราคาหรือรายละเอียด ให้ยกเลิกแล้วสร้างลิงก์ใหม่", yes: "ยกเลิกลิงก์", no: "ยังก่อน", deletes: true) { try await cancel(d) }
            }
        }
        .task { await fees.load() }
    }

    private func part(_ title: String, _ count: Int, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) { Text(title).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader); if count > 0 { Text("\(count)").font(.app(.heading)).monospacedDigit().foregroundStyle(.ink2) } }.padding(.horizontal, 4)
            content()
        }
    }

    @ViewBuilder private func work(_ all: [Order]) -> some View {
        let active = all.filter(\.isLive), done = all.filter { [.completed, .refunded].contains($0.status) }
        if active.isEmpty { Text("ตอนนี้ไม่มีงานค้าง").font(.app(.body)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch) } else { Rows(active) { CreatorOrderRow(o: $0) } }
        if !done.isEmpty {
            Hairline()
            DisclosureGroup(isExpanded: $finished) { Rows(done) { CreatorOrderRow(o: $0) } } label: { Text("งานที่จบแล้ว \(done.count)").font(.app(.body, .medium)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch) }.tint(.ink2)
        }
    }

    private func reload() async {
        async let a: Void = invites.load(), b: Void = orders.load(), c: Void = links.load()
        _ = await (a, b, c)
    }

    private func answer(_ i: CampaignInvite, _ body: JSONValue) async throws {
        let r: Answered = try await API.send("POST", "/v1/hub/invites/\(i.id)", body)
        withAnimation(.move) { invites.set((invites.value ?? []).map { x in guard x.id == i.id else { return x }; var n = x; n.status = r.status; n.price = r.price; return n }) }
        Haptic.done()
        Toast.show(r.status == .declined ? "ตอบแบรนด์แล้ว" : "ส่งให้แบรนด์แล้ว")
        Task { await Waiting.shared.load(force: true) }
    }

    private func cancel(_ d: DealInvite) async throws {
        let r: DealLinkForm.Answer = try await API.send("POST", "/v1/market/deals/\(d.id)/cancel")
        withAnimation(.move) { links.set((links.value ?? []).map { $0.id == d.id ? r.deal : $0 }) }
    }
}
