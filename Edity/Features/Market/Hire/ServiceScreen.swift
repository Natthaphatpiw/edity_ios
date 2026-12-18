import SwiftUI

/// One service: who makes it, the packages to choose between, what to add, and what it all comes to.
struct ServiceScreen: View {
    let id: String
    @State private var page: Loader<ServicePage>
    @State private var pick = ServicePick()
    @State private var feePct: Double?
    @State private var session = Session.shared

    init(id: String) { self.id = id; _page = State(initialValue: Loader { try await API.get("/v1/market/services/\(id)") }) }

    private var fee: Double { feePct ?? Fees.shared.now.buyerPct }

    var body: some View {
        Screen("บริการ", refresh: { await page.load() }) {
            Load(page) { d in content(d) } skeleton: { CardBones(count: 3, height: 230) }
        } trailing: {
            if let d = page.value, d.service.status == "published", !d.service.removed, !d.creator.demo { ShareRound("/hire/services/\(d.service.id)", d.service.title) }
            if let d = page.value, !d.own {
                SafetyMenu(what: .init(target: .service, id: d.service.id, name: d.service.title), label: "รายงานบริการนี้", person: d.creator.demo ? nil : .init(id: d.creator.id, name: d.creator.name)) { Router.shared.back() }
            }
        } bottom: {
            if let d = page.value, !d.own, let p = pick.package(d.service) { HireBar(total: pick.total(p, fee)) { try await order(d.service) } }
        }
        .task(id: session.user?.id) {
            await Fees.shared.load()
            // brands on a paid plan pay a smaller fee
            if session.signedIn { feePct = (try? await API.get("/v1/employer/plan") as EmployerPlanState)?.current.buyerFeePct }
        }
    }

    @ViewBuilder private func content(_ d: ServicePage) -> some View {
        let s = d.service, c = d.creator
        if s.removed { RemovedNote(.service) }
        Card {
            Text(s.title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            Button { Router.shared.go(.creator(c.handle)) } label: {
                HStack(spacing: 12) {
                    Avatar(c.name, image: c.avatar, size: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        PersonName(c.name, verified: c.verified, demo: c.demo)
                        HStack(spacing: 10) { Text(Labels.levelLabel[c.level]).font(.app(.small)).foregroundStyle(.ink2); Rating(s.rating, s.reviewCount) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(RowPress())
            if !c.demo, !s.cover.isEmpty { Picture(s.cover).aspectRatio(16 / 9, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous)).accessibilityHidden(true) }
            if !c.demo, !c.portfolio.isEmpty { PortfolioStrip(items: c.portfolio) }
        }
        ServicePackages(service: s, own: d.own, pick: pick)
        if let p = pick.package(s) { ServiceTotal(package: p, pick: pick, feePct: fee, own: d.own) }
        Card {
            CardHead("รายละเอียดงาน")
            Text(s.description).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled)
            Flow(spacing: 14) { Text("ลงที่").foregroundStyle(.ink2); ForEach(s.platforms, id: \.self) { p in HStack(spacing: 6) { PlatformMark(p, 16); Text(Labels.platforms[p]).foregroundStyle(.ink) } } }.font(.app(.small))
        }
        if !s.faq.isEmpty {
            Card {
                CardHead("คำถามที่พบบ่อย")
                VStack(alignment: .leading, spacing: 14) { ForEach(s.faq, id: \.q) { f in VStack(alignment: .leading, spacing: 2) { Text(f.q).font(.app(.body, .medium)).foregroundStyle(.ink); Text(f.a).font(.app(.body)).foregroundStyle(.ink2) } } }
            }
        }
        ReviewsCard(creator: c.id, reviews: Paged(d.reviews, d.reviewsPage), scores: d.reviewScores)
        WorkRecord(creator: c, person: true)
        let near = Array((d.more.isEmpty ? d.similar : d.more).prefix(4))
        if !near.isEmpty { Card(spacing: 4) { CardHead(d.more.isEmpty ? "บริการใกล้เคียง" : "บริการอื่นของ \(c.name)"); Rows(near) { ServiceRow(service: $0, named: d.more.isEmpty) } } }
    }

    private func order(_ s: ServiceCard) async throws {
        let room: OrderRoom = try await API.send("POST", "/v1/market/orders", pick.body(s))
        Router.shared.go(.order(room.order.id))
    }
}

struct ServicePage: Decodable {
    var service: ServiceCard
    var creator: CreatorProfile
    var reviews: [OrderReview]
    /// `reviews` is the first page of them
    var reviewsPage: PageInfo?
    /// the averages over every review
    var reviewScores: OrderReviewScores?
    var more: [ServiceCard]
    var similar: [ServiceCard]
    var mine: Bool?
    /// the public profile leaves the owner's account id out, so profiles are compared
    @MainActor var own: Bool { mine == true || (Session.shared.user?.creatorId).map { $0 == creator.id } ?? false }
}

/// the price and the way on, always in sight
private struct HireBar: View {
    let total: Double
    let order: () async throws -> Void
    @State private var session = Session.shared
    var body: some View {
        if session.signedIn {
            ActionButton("จ้าง \(Fmt.baht(total))", busy: "กำลังสร้างออเดอร์", work: order)
        } else if session.ready {
            Button("เข้าสู่ระบบเพื่อจ้าง") { Router.shared.signIn() }.buttonStyle(.inkLarge)
        }
    }
}
