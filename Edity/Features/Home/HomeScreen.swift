import SwiftUI

/// The greeting with น้อง Edity behind the two big tiles, the tools, then what is new. In a wide window
/// the first part is `HomeDesk`, and the jobs stand beside the creators.
struct HomeScreen: View {
    @State private var session = Session.shared
    @State private var jobs = Loader<Paged<JobPost>> { try await API.get("/v1/market/jobs", ["limit": "4"]) }
    @State private var templates = Loader<Paged<ClipTemplate>> { try await API.get("/v1/templates", ["sort": "popular", "limit": "60"]) }
    @State private var people = Loader<Paged<ServiceCard>> { try await API.get("/v1/market/services", ["sort": "recommended", "limit": "3"]) }
    @State private var coming: [PlannerItem] = []
    /// whose planner was read; until then the card says nothing
    @State private var read: String?
    @State private var scrolled = false
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.horizontalSizeClass) private var width
    private var router: Router { .shared }
    private var next: PlannerItem? { coming.first }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.gap) {
                if router.wide { HomeDesk { comingUp } } else { hero }
                ToolGrid(tools: Tool.home)
                if router.wide { HomePair { jobsCard; hire }.padding(.top, 4) } else { newJobs.padding(.top, 8) }
                rack.padding(.top, 8)
                if !router.wide { hire.padding(.top, 4) }
            }
            .environment(\.widePage, router.wide)
            .frame(maxWidth: router.wide ? Metrics.page : Metrics.column, alignment: .leading)
            .padding(.horizontal, Metrics.gutter).padding(.bottom, 28).frame(maxWidth: .infinity)
        }
        .refreshable { await reload() }
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in scrolled = now }
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack { Image(.wordmark).resizable().scaledToFit().frame(height: 27).accessibilityLabel("Edity"); Spacer(); AccountPills() }
                .clearOfWindowButtons().frame(minHeight: 48).frame(maxWidth: router.wide ? Metrics.page : Metrics.column).padding(.horizontal, Metrics.gutter + 4).padding(.vertical, 6).frame(maxWidth: .infinity)
                .background { TopFade(on: scrolled, tall: true) }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { TabBarRoom() }
        .background { SkyTop(tall: true) }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationTitle("หน้าแรก")
        .task(id: session.user?.id) { await loadNext() }
    }

    private func reload() async {
        async let a: Void = jobs.load(); async let b: Void = templates.load(); async let c: Void = people.load(); async let d: Void = loadNext(); async let e: Void = Waiting.shared.load(force: true); async let f: Void = session.refresh()
        _ = await (a, b, c, d, e, f)
    }

    /// the nearest things on the planner that are not posted yet
    private func loadNext() async {
        let me = session.user?.id
        if read != me { coming = [] }
        guard let me, let p: PlannerData = try? await API.get("/v1/hub/planner") else { coming = []; return }
        read = me
        let today = Fmt.day()
        coming = Array(p.items.filter { ($0.date ?? "") >= today && $0.status != .posted }.sorted { "\($0.date ?? "") \($0.time ?? "99")" < "\($1.date ?? "") \($1.time ?? "99")" }.prefix(3))
    }

    // MARK: hero

    /// with large type the words need the whole width of a phone, so น้อง Edity steps aside
    private var big: Bool { type.isAccessibilitySize || type >= .xxLarge && width != .regular }

    private var hero: some View {
        VStack(spacing: 18) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("วันนี้ตัดคลิป\nอะไรดี").font(.app(.hero, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    if let next {
                        Button { router.go(to: .me, .planner) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 6) { Text("\(when(next)) \(next.title)").lineLimit(2).multilineTextAlignment(.leading); Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)) }
                                .font(.app(.small, .medium)).foregroundStyle(.n700).frame(minHeight: Metrics.touch).contentShape(.rect)
                        }
                        .buttonStyle(Press())
                    } else { Text("ใส่คลิปแล้วให้ Edity ตัด\nหรือเลือกเครื่องมือด้านล่าง").font(.app(.small)).foregroundStyle(.n700) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 8).padding(.top, big ? 12 : 26).frame(maxWidth: .infinity, alignment: .leading)
                if !big { Color.clear.frame(width: 160, height: 1) }
            }
            // the words may grow; the tiles are always under them
            .frame(minHeight: big ? nil : 152, alignment: .top)
            // side by side there is no room left for a whole word at the largest sizes
            (type.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))) {
                BigTile(.scissors, "ตัดคลิป", "เริ่มใหม่") { router.openStudio(.init()) }
                BigTile(.briefcase, "หางาน", "จากแบรนด์") { router.workSide = .take; router.go(to: .work) }
            }
        }
        // her feet stand behind the tiles
        .background(alignment: .topTrailing) { if !big { Image(.star).resizable().scaledToFit().frame(width: 176).padding(.top, 6).accessibilityHidden(true) } }
    }

    /// the card of a wide page while the planner has nothing to show
    @ViewBuilder private var nextTask: some View {
        if let next { Row(.calendar, next.title, sub: "งานถัดไป \(when(next))") { router.go(to: .me, .planner) }.lineLimit(2) }
        else if session.ready, !session.signedIn { Row(.calendar, "เริ่มใช้ได้ฟรี", sub: "บัญชีเดียวใช้ได้ทั้งตัดคลิป ลงแผนโพสต์ และรับงาน") { router.signIn() } }
        else if read != nil { Row(.calendar, "ยังไม่มีงานข้างหน้า", sub: "ใส่วันถ่ายและวันลงโพสต์ไว้ แล้วจะขึ้นที่นี่") { router.go(to: .me, .planner) } }
        else { Row(.calendar, "งานถัดไป", sub: "ดูแผนของคุณในแพลนเนอร์") { router.go(to: .me, .planner) } }
    }

    /// the same on a wide page, with room for three
    private var comingUp: some View {
        Card(spacing: 6) {
            if coming.isEmpty { nextTask } else {
                CardHead("งานถัดไป") { router.go(to: .me, .planner) }
                Rows(coming) { i in Row(.calendar, i.title, sub: when(i)) { router.go(to: .me, .planner) }.lineLimit(2) }
            }
        }
    }

    private func when(_ i: PlannerItem) -> String {
        let day = i.date == Fmt.day() ? "วันนี้" : i.date == Fmt.day(.now.addingTimeInterval(86_400)) ? "พรุ่งนี้" : Fmt.thai(i.date)
        return i.time.map { "\(day) \($0)" } ?? day
    }

    // MARK: sections

    private var newJobs: some View {
        VStack(alignment: .leading, spacing: 10) {
            jobsHead
            Load(jobs) { page in
                if page.items.isEmpty { Card { noJobs } }
                else { Card(padding: 0) { Rows(Array(page.items.prefix(4))) { JobRow(job: $0) }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 5) } }
            } skeleton: { Card { RowSkeleton(rows: 3) } }
        }
    }

    private var jobsHead: some View { CardHead("งานใหม่จากแบรนด์") { router.workSide = .take; router.go(to: .work) } }
    private var noJobs: some View { Text("ยังไม่มีประกาศที่เปิดรับตอนนี้").font(.app(.body)).foregroundStyle(.ink2) }
    private var jobsCard: some View {
        Card {
            jobsHead
            Load(jobs) { page in
                if page.items.isEmpty { noJobs } else { Rows(Array(page.items.prefix(4))) { JobRow(job: $0) } }
            } skeleton: { RowSkeleton(rows: 4) }
            .fillsRow()
        }
    }

    private var rack: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardHead("หยิบเทมเพลตไปใช้") { router.go(.templates(category: nil)) }
            Load(templates) { page in
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 12) { ForEach(onePerKind(page.items, 8)) { TemplateTile(template: $0).frame(width: 142) } }.padding(.horizontal, Metrics.gutter).scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned).scrollIndicators(.hidden).safeAreaPadding(0).padding(.horizontal, -Metrics.gutter)
            } skeleton: { HStack(spacing: 12) { ForEach(0..<3, id: \.self) { _ in Bone(height: 230, radius: 18) } } }
        }
    }

    private var hire: some View {
        Card(.sky) {
            CardHead("หาครีเอเตอร์มาทำคลิป", sub: "ค้นตามประเภทและงบ จ่ายแล้วเงินพักไว้จนกว่างานจะผ่าน")
            Load(people) { page in
                Rows(Array(page.items.prefix(3))) { s in
                    Row(s.creator.name, sub: Labels.marketCategories[s.category] + (s.creator.platforms.first.map { " \(Fmt.count($0.followers)) ผู้ติดตาม" } ?? ""), chevron: false) { router.go(.service(s.id)) } media: { Avatar(s.creator.name, image: s.creator.avatar) } trailing: {
                        VStack(alignment: .trailing, spacing: 0) { Text("เริ่มต้น").font(.app(.tiny)).foregroundStyle(.ink2); Text(Fmt.baht(s.startingPrice)).oneLine().font(.app(.body, .semibold)).monospacedDigit().foregroundStyle(.ink) }
                    }
                }
            } skeleton: { RowSkeleton(rows: 3) }
            .fillsRow()
            Button("จ้างครีเอเตอร์") { router.workSide = .hire; router.go(to: .work) }.buttonStyle(.lineLarge)
        }
    }
}

/// one of the two big white tiles the mascot stands behind
private struct BigTile: View {
    let icon: DuoIcon, title: String, sub: String
    let action: () -> Void
    init(_ icon: DuoIcon, _ title: String, _ sub: String, action: @escaping () -> Void) { self.icon = icon; self.title = title; self.sub = sub; self.action = action }
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Duo(icon, 30)
                VStack(alignment: .leading, spacing: 0) { Text(title).font(.app(.lead, .semibold)).foregroundStyle(.ink); Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
                Spacer(minLength: 0)
            }
            .lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 18).frame(minHeight: 92).frame(maxWidth: .infinity).cardSurface()
        }
        .buttonStyle(Press())
    }
}

/// Edity's own first styles are all shown on one take; a short row shows one of each kind instead.
func onePerKind(_ all: [ClipTemplate], _ n: Int) -> [ClipTemplate] {
    var kinds = Set<String>(), shown = false
    let first = all.filter { t in
        let same = t.cover.contains(/\/tpl\/(capcut|cinema|full|glitch|meme|minimal|paper|podcast|punch|scrapbook|tutor)\./)
        if kinds.contains(t.category.rawValue) || (same && shown) { return false }
        shown = shown || same
        kinds.insert(t.category.rawValue)
        return true
    }
    let ids = Set(first.map(\.id))
    return Array((first + all.filter { !ids.contains($0.id) }).prefix(n))
}
