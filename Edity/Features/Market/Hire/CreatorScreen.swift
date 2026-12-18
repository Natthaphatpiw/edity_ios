import SwiftUI

/// A creator as an employer sees them: the person and their numbers, the work, where they post, what they sell.
struct CreatorScreen: View {
    let id: String
    @State private var page: Loader<CreatorPage>
    @State private var pick: String?
    @State private var session = Session.shared

    init(id: String) { self.id = id; _page = State(initialValue: Loader { try await API.get("/v1/market/creators/\(id)") }) }

    var body: some View {
        ScrollViewReader { scroll in
            Screen("ครีเอเตอร์", refresh: { await page.load() }) {
                Load(page) { d in content(d) } skeleton: { CardBones(count: 3, height: 240) }
            } trailing: {
                if let d = page.value, d.mine != true {
                    SaveStar(creator: d.card)
                    SafetyMenu(what: .init(target: .user, id: d.creator.id, name: d.creator.name), label: "รายงานโปรไฟล์นี้", person: d.creator.demo ? nil : .init(id: d.creator.id, name: d.creator.name), page: share(d.creator)) { Router.shared.back() }
                }
                if let c = page.value?.creator, page.value?.mine == true, let p = share(c) { ShareRound(p.path, p.title) }
            } bottom: {
                if let d = page.value, !d.services.isEmpty, d.creator.availability != "closed", d.mine != true {
                    if pick != nil || d.services.count == 1 { Button("ดูแพ็กเกจ") { Router.shared.go(.service(pick ?? d.services[0].id)) }.buttonStyle(.inkLarge) }
                    else { Button("ดูบริการและราคา เริ่มต้น \(Fmt.baht(d.rate))") { withAnimation(.move) { scroll.scrollTo("services", anchor: .top) } }.buttonStyle(.inkLarge) }
                }
            }
        }
        // asked again once the account is known, so "mine" and "saved" are right
        .onChange(of: session.user?.id) { _, _ in Task { await page.load() } }
    }

    /// a sample person has no page to send to anyone, and a draft is seen by nobody else
    private func share(_ c: CreatorProfile) -> PageLink? { c.demo || c.status != "published" ? nil : PageLink("/hire/creators/\(c.handle)", c.name) }

    @ViewBuilder private func content(_ d: CreatorPage) -> some View {
        let c = d.creator
        if d.mine == true {
            let draft = c.status == "draft"
            VStack(alignment: .leading, spacing: 8) {
                Note(draft ? "โปรไฟล์นี้ยังเป็นฉบับร่าง มีแค่คุณที่เห็นหน้านี้" : "นี่คือโปรไฟล์ของคุณ แบบที่นายจ้างเห็น", .sky)
                Button(draft ? "กรอกต่อ" : "แก้ไขโปรไฟล์") { Router.shared.go(.hubProfile) }.buttonStyle(.line)
            }
        }
        CreatorPersonCard(creator: c)
        if !c.portfolio.isEmpty { work(c) }
        CreatorServices(page: d, pick: $pick).id("services")
        if !c.platforms.isEmpty { CreatorChannels(creator: c) }
        WorkRecord(creator: c)
        if !d.templates.isEmpty {
            Card { CardHead("เทมเพลตที่ขาย"); TileGrid(row: 18) { ForEach(d.templates) { TemplateTile(template: $0) } } }
        }
        ReviewsCard(creator: c.id, reviews: Paged(d.reviews, d.reviewsPage))
    }

    private func work(_ c: CreatorProfile) -> some View {
        Card {
            CardHead("ผลงาน")
            if c.demo {
                VStack(spacing: 0) { ForEach(Array(c.portfolio.enumerated()), id: \.offset) { i, p in if i > 0 { Hairline() }; HStack(spacing: 14) { PlatformMark(p.platform, 22); Text(p.title).foregroundStyle(.ink); Spacer(minLength: 8); Text("\(Fmt.count(p.views)) วิว").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }.font(.app(.body)).padding(.vertical, 12) } }
            } else if c.portfolio.count > 3 {
                PortfolioStrip(items: c.portfolio)
            } else {
                HStack(alignment: .top, spacing: 12) { ForEach(Array(c.portfolio.enumerated()), id: \.offset) { _, p in PortfolioTile(item: p).frame(maxWidth: c.portfolio.count == 1 ? 200 : .infinity) } }
            }
        }
    }
}

struct CreatorPage: Decodable {
    var creator: CreatorProfile
    var services: [ServiceCard]
    var reviews: [OrderReview]
    /// `reviews` is the first page of them
    var reviewsPage: PageInfo?
    var templates: [ClipTemplate]
    /// the signed-in account owns this profile
    var mine: Bool?
    /// the signed-in account keeps this creator in its list
    var saved: Bool?

    /// lowest price known for one clip
    var rate: Double { creator.rateFrom > 0 ? creator.rateFrom : services.filter { !$0.removed }.map(\.startingPrice).min() ?? 0 }
    /// the part of the profile that lists and the save star work with
    var card: CreatorCard { var c = CreatorCard(); c.id = creator.id; c.handle = creator.handle; c.name = creator.name; c.avatar = creator.avatar; c.saved = saved; return c }
}

private struct CreatorPersonCard: View {
    let creator: CreatorProfile
    private var about: [(String, String)] {
        let c = creator, a = c.audience
        let watching = [a.femalePct.map { "ผู้หญิง \(Int($0))%" }, (a.ages ?? []).isEmpty ? nil : "อายุ \(a.ages!.map(\.rawValue).joined(separator: ", ")) ปี", a.note].compactMap { $0 }.filter { !$0.isEmpty }
        return [("หมวด", c.categories.map { Labels.marketCategories[$0] }), ("สไตล์คลิป", c.styles.map { Labels.contentStyles[$0] }), ("รับงานแบบ", c.dealTypes.map { Labels.dealTypes[$0] }), ("คนดู", watching)].filter { !$0.1.isEmpty }.map { ($0.0, $0.1.joined(separator: ", ")) }
    }

    var body: some View {
        let c = creator
        Card(spacing: 16) {
            HStack(spacing: 16) {
                Avatar(c.name, image: c.avatar, size: 84)
                VStack(alignment: .leading, spacing: 4) {
                    PersonName(c.name, verified: c.verified, demo: c.demo, step: .heading)
                    FactLine("@\(c.handle)", c.city, Labels.levelLabel[c.level])
                    Text("เข้าร่วม \(Fmt.thai(c.joinedAt))").font(.app(.small)).foregroundStyle(.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !c.tagline.isEmpty || !c.bio.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    if !c.tagline.isEmpty { Text(c.tagline).font(.app(.lead, .medium)) }
                    if !c.bio.isEmpty { Text(c.bio).font(.app(.body)).textSelection(.enabled) }
                }
                .foregroundStyle(.ink)
            }
            numbers
            if !about.isEmpty { VStack(alignment: .leading, spacing: 10) { ForEach(about, id: \.0) { k, v in VStack(alignment: .leading, spacing: 0) { Text(k).font(.app(.small)).foregroundStyle(.ink2); Text(v).font(.app(.body)).foregroundStyle(.ink) } } } }
        }
    }

    /// what an employer compares first, the biggest channel leading
    private var numbers: some View {
        VStack(spacing: 0) {
            if let top = creator.platforms.top, top.followers > 0 {
                Beside(alignment: .firstTextBaseline, spacing: 8) {
                    HStack(spacing: 8) { PlatformMark(top.platform, 18); Text("ผู้ติดตาม \(Labels.platforms[top.platform])") }.font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity, alignment: .leading)
                    Text(Fmt.count(top.followers)).font(.app(.title, .semibold)).foregroundStyle(.ink)
                }
                if top.avgViews > 0 { Pair("ยอดดูเฉลี่ยต่อคลิป", Fmt.count(top.avgViews)) }
            }
            Beside { Text("รีวิวจากผู้จ้าง").font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity, alignment: .leading); Rating(creator.rating, creator.reviewCount) }.padding(.vertical, 9)
        }
        .monospacedDigit().plate()
    }
}

/// what they sell, from how much, and the way on
private struct CreatorServices: View {
    let page: CreatorPage
    @Binding var pick: String?
    var body: some View {
        let c = page.creator, closed = c.availability == "closed"
        Card {
            CardHead("บริการ")
            HStack(spacing: 8) {
                Circle().fill(closed ? AnyShapeStyle(.n400) : AnyShapeStyle(c.availability == "limited" ? .warn : .good)).frame(width: 9, height: 9).accessibilityHidden(true)
                Text(Labels.availability[c.availability]).font(.app(.small, .medium)).foregroundStyle(.ink)
                Spacer(minLength: 8)
                if page.rate > 0 { HStack(alignment: .firstTextBaseline, spacing: 5) { Text("เริ่มต้น").font(.app(.small)); Text(Fmt.baht(page.rate)).oneLine().font(.app(.heading, .semibold)).foregroundStyle(.ink); Text("ต่อคลิป").font(.app(.small)) }.monospacedDigit().foregroundStyle(.ink2) }
                else { Text("ยังไม่ระบุราคา").font(.app(.small)).foregroundStyle(.ink2) }
            }
            if page.services.isEmpty {
                Text("ยังไม่ได้ลงบริการ ถ้าอยากร่วมงานกับครีเอเตอร์คนนี้ ลงประกาศงานแล้วรอข้อเสนอได้").font(.app(.small)).foregroundStyle(.ink2)
                Button("ลงประกาศงาน") { Router.shared.go(.jobNew) }.buttonStyle(.line)
            } else {
                VStack(spacing: 10) { ForEach(page.services) { s in OptionBox(title: s.title, text: s.removed ? RemovedTag.text : s.reviewCount > 0 ? "\(String(format: "%.1f", s.rating)) ดาว จาก \(Int(s.reviewCount)) รีวิว" : "ยังไม่มีรีวิว", foot: "เริ่มต้น \(Fmt.baht(s.startingPrice))", on: (pick ?? (page.services.count == 1 ? s.id : nil)) == s.id) { pick = s.id } } }
                if closed || page.mine == true { Button("ดูแพ็กเกจ") { Router.shared.go(.service(pick ?? (page.services.first { !$0.removed } ?? page.services[0]).id)) }.buttonStyle(.line) }
                SafePayNote()
            }
        }
    }
}

private struct CreatorChannels: View {
    let creator: CreatorProfile
    var body: some View {
        Card(spacing: 6) {
            CardHead("ช่องทาง")
            ForEach(Array(creator.platforms.enumerated()), id: \.offset) { i, p in
                if i > 0 { Hairline() }
                HStack(spacing: 14) {
                    PlatformMark(p.platform, 24)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Labels.platforms[p.platform]).font(.app(.body, .medium)).foregroundStyle(.ink)
                        FactLine("\(Fmt.count(p.followers)) ผู้ติดตาม", p.avgViews > 0 ? "ดูเฉลี่ย \(Fmt.count(p.avgViews))" : nil)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if let u = safeLink(p.url) { Link("เปิดช่อง", destination: u).font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) }
                }
                .padding(.vertical, 8)
            }
            if !creator.demo { Text("ตัวเลขผู้ติดตามและคนดูเป็นข้อมูลที่ครีเอเตอร์กรอกเอง เปิดช่องจริงเพื่อตรวจได้").font(.app(.small)).foregroundStyle(.ink2) }
        }
    }
}
