import SwiftUI

/// What the creator sells: each service with its state, and one tap to open, pause or look at it as a buyer.
struct ServicesScreen: View {
    private static let most = 12
    @State private var services = Loader<Paged<CreatorService>> { try await API.get("/v1/hub/services") }
    @State private var overview = Loader<HubOverview> { try await API.get("/v1/hub/overview") }
    @State private var catalog = Loader<PaymentCatalog> { try await API.get("/v1/payments/catalog") }
    @State private var fees = Fees.shared
    @State private var leaving: CreatorService?
    @State private var boosted = false

    private var items: [CreatorService] { services.value?.items ?? [] }
    private var open: Bool { overview.value?.profile.status == "published" }
    private var fee: Double { Session.shared.isPro ? fees.now.creatorProPct : fees.now.creatorPct }

    var body: some View {
        Screen("บริการที่ขาย", wide: true, refresh: { await read() }) {
            if overview.value != nil, !open {
                Card(spacing: 6) {
                    Text("โปรไฟล์ของคุณยังเป็นฉบับร่าง บริการจะขึ้นให้นายจ้างเห็นเมื่อเปิดโปรไฟล์แล้ว").font(.app(.body)).foregroundStyle(.warn)
                    TextLink("ไปเปิดโปรไฟล์") { Router.shared.go(.hubProfile) }
                }
                .reading()
            }
            Load(services) { _ in
                if items.isEmpty {
                    Card { EmptyNote(.store, "ยังไม่มีบริการ", "บริการคือสิ่งที่คุณรับทำเป็นประจำ เช่น รีวิวสินค้า 1 คลิป ตั้งราคาและวันส่งไว้ครั้งเดียว ไม่ต้องตอบคำถามเรื่องราคาซ้ำทุกครั้ง", button: "ลงบริการแรก") { Router.shared.go(.serviceEdit(nil)) } }.reading()
                    how.reading()
                } else {
                    if Router.shared.wide { CardGrid { cards } } else { VStack(spacing: Metrics.gap) { cards }.scrollTargetLayout() }
                    if items.count >= Self.most { Text("ลงบริการได้สูงสุด \(Self.most) รายการ ลบหรือรวมรายการที่ไม่ใช้ก่อนเพิ่มใหม่").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4) }
                    how
                }
            } skeleton: { CardGrid { ForEach(0..<3, id: \.self) { _ in Card { Bone(height: 84); Bone(width: 180) } } } }
            if open, items.contains(where: { $0.status == "published" && !$0.removed }) { boost.reading() }
        } bottom: {
            if !items.isEmpty, items.count < Self.most { Button("ลงบริการใหม่") { Router.shared.go(.serviceEdit(nil)) }.buttonStyle(.inkLarge) }
        }
        .sheet(item: $leaving) { s in
            AskPanel(title: "ลบบริการนี้?", text: "“\(s.title)” จะหายไปจากรายการบริการของคุณ กู้คืนไม่ได้", yes: "ลบบริการ", no: "ไม่ลบ", hold: "กดค้างเพื่อลบบริการ") {
                try await API.tell("DELETE", "/v1/hub/services/\(s.id)")
                if var p = services.value { p.items.removeAll { $0.id == s.id }; withAnimation(.move) { services.set(p) } }
            }
        }
        .onPaid(.profileBoost) { withAnimation(.move) { boosted = true } }
        .task { async let a: Void = overview.load(); async let b: Void = catalog.load(); async let c: Void = fees.load(); _ = await (a, b, c) }
    }

    private func read() async { async let a: Void = services.load(); async let b: Void = overview.load(); _ = await (a, b) }

    private struct One: Decodable { let service: CreatorService }
    /// shows at once; what the server refuses goes back, and the caller says why
    private func turn(_ s: CreatorService, on: Bool) async throws {
        func put(_ x: CreatorService) { if var p = services.value, let i = p.items.firstIndex(where: { $0.id == s.id }) { p.items[i] = x; withAnimation(.move) { services.set(p) } } }
        var now = s
        now.status = on ? "published" : "paused"
        put(now)
        do { let a: One = try await API.send("PUT", "/v1/hub/services/\(s.id)", on ? ["publish": true] : ["status": "paused"]); put(a.service) } catch { put(s); throw error }
    }

    private var cards: some View { ForEach(items) { s in OwnServiceCard(service: s, open: open, turn: { try await turn(s, on: $0) }, delete: { leaving = s }) } }

    private var how: some View { Text("นายจ้างสั่งได้เลยแล้วจ่ายผ่าน Safe Pay Edity หักค่าบริการ \(pct(fee)) จากยอดที่คุณตั้งเมื่องานจบ").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4) }

    /// paid: the profile comes up first in search for a while. Shown only where it is sold.
    @ViewBuilder private var boost: some View {
        if let c = catalog.value, c.mode != .closed, AppConfig.shared.digitalSales, let a = c.addons.first(where: { $0.kind == "profile_boost" }) {
            Card(.sky, spacing: 10) {
                CardHead("ให้นายจ้างเห็นโปรไฟล์ก่อน \(Int(a.days)) วัน", sub: boosted ? "ดันโปรไฟล์แล้ว ขึ้นก่อนในหน้าหาครีเอเตอร์ไปอีก \(Int(a.days)) วัน" : "โปรไฟล์ขึ้นก่อนในหน้าหาครีเอเตอร์ พร้อมป้าย โปรโมต ซื้อซ้ำระหว่างนั้นจะต่อวันให้")
                Button("ดันโปรไฟล์ \(Fmt.baht(a.priceThb))") { Router.shared.sheet = .checkout(.profileBoost, itemId: "") }.buttonStyle(.line)
            }
        }
    }
}

private struct OwnServiceCard: View {
    let service: CreatorService
    let open: Bool
    let turn: (Bool) async throws -> Void
    let delete: () -> Void
    private var live: Bool { service.status == "published" && !service.removed }
    /// what was taken down cannot be edited: its card opens the page as it was
    private func change(to on: Bool) { Task { do { try await turn(on) } catch { Problem.show(error) } } }
    private func openIt() { Router.shared.go(service.removed ? .service(service.id) : .serviceEdit(service.id)) }

    var body: some View {
        Card(spacing: 14) {
            Button(action: openIt) {
                // beside a picture there is no room for a whole price at the largest sizes
                Beside(alignment: .top, spacing: 14) {
                    ZStack { Color.n100; if service.cover.isEmpty { Duo(.store, 28) } else { Picture(service.cover) } }
                        .frame(width: 96, height: 72).clipShape(.rect(cornerRadius: 14, style: .continuous)).opacity(live ? 1 : 0.7).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(service.title).font(.app(.body, .medium)).foregroundStyle(.ink).multilineTextAlignment(.leading).lineLimit(3)
                        if service.removed { RemovedTag() } else { Tag(Labels.serviceStatus[service.status], live ? .good : .plain) }
                        FactLine(Labels.marketCategories[service.category], service.orders > 0 ? "ขายแล้ว \(Int(service.orders)) ครั้ง" : "ยังไม่มีออเดอร์")
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("เริ่มต้น").font(.app(.small)).foregroundStyle(.ink2)
                            Text(Fmt.baht(service.packages.map(\.price).min() ?? 0)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(RowPress()).fillsRow()
            if service.removed { RemovedNote(.service) }
            HStack(spacing: 8) {
                Flow(spacing: 8) {
                    if service.removed { Button("ดูบริการ", action: openIt).buttonStyle(.lineSmall) }
                    else if live { Button("ดูหน้าขาย") { Router.shared.go(.service(service.id)) }.buttonStyle(.lineSmall) }
                    if !service.removed { Button("แก้ไข", action: openIt).buttonStyle(.lineSmall) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if live || service.orders == 0 || switches {
                    Menu {
                        if switches { Button(live ? "พักการขาย" : "เปิดขาย", systemImage: live ? "pause" : "play") { change(to: !live) } }
                        if live { ShareLink(item: siteLink("/hire/services/\(service.id)")) { Label("ส่งต่อหน้าขาย", systemImage: "square.and.arrow.up") } }
                        if service.orders == 0 { Button("ลบ", systemImage: "trash", role: .destructive, action: delete) }
                    } label: { MoreDots() }
                    .accessibilityLabel("ตัวเลือกของ \(service.title)")
                }
            }
            if !service.removed {
                Hairline()
                SavingSwitch("เปิดขาย", sub: live ? nil : open ? "นายจ้างยังไม่เห็นบริการนี้" : "เปิดโปรไฟล์ก่อน แล้วค่อยเปิดขาย", on: live, save: turn).disabled(!switches).padding(.vertical, -6)
            }
        }
        .swipes(switches && !Router.shared.wide ? [SwipeAction(live ? "พัก" : "เปิด", live ? "pause.fill" : "play.fill", live ? .plain : .good) { change(to: !live) }] : [])
    }
    /// a draft may open only once the profile is open
    private var switches: Bool { !service.removed && (live || open) }
}
