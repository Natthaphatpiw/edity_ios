import Foundation

/// The five places of the tab bar.
enum Place: String, CaseIterable, Identifiable {
    case home, work, edity, chats, me
    var id: String { rawValue }
    var title: String { switch self { case .home: "หน้าแรก"; case .work: "งาน"; case .edity: "Edity"; case .chats: "แชท"; case .me: "ฉัน" } }
    var icon: DuoIcon { switch self { case .home: .home; case .work: .briefcase; case .edity: .bolt; case .chats: .chat; case .me: .user } }
}

/// Every screen that is pushed. The view for each one is picked in `Destination`.
enum Route: Hashable {
    // home and making
    case tools, images, stylePacks, myStyles
    case templates(category: String?), template(String), templateNew
    // market
    case job(String), jobNew
    /// `indirect` here and below: a whole job inside the value made every copy of a route take kilobytes of the stack
    indirect case jobEdit(JobPost)
    case service(String), creator(String), mediaKit(handle: String)
    case forBrands, forCreators
    case order(String), deal(token: String), review(token: String)
    // creator hub
    case planner, plannerItem(String), videos, video(String), portfolio, channel, hubProfile, services, serviceEdit(String?), deals, kitSettings, finance, hubPlan
    /// the media kit opened on what brands wrote
    case kitBrands
    /// the library while a draft is being picked for an order, the links clients check with, and a clip on its way to the profile
    case videosFor(order: String), videoFor(String, order: String), videoLinks, portfolioWith(video: String)
    // employer
    case employer, employerFind, employerMatch, employerSaved, employerJobs, campaigns, campaign(String), packs, employerOrders, employerPlan, employerProfile
    /// the campaign form: a new one, on a paid clip pack when `pack` names its order, or an existing one
    case campaignNew(pack: String?), campaignEdit(String)
    // account
    case credits, memory, myTemplates, settings, accountName, accountEmail, accountPassword, accountDevices, accountLinks, accountBlocked, accountDelete, terms, privacy, support
    #if DEBUG
    case gallery
    #endif
}

/// What covers the whole screen: the editor, and a clip being cut.
enum Cover: Identifiable, Hashable {
    /// a new project, one kept on this device, or one the server made
    case editor(EditorStart)
    indirect case studio(StudioStart)
    var id: String { switch self { case .editor(let s): "editor-\(s.hashValue)"; case .studio(let s): "studio-\(s.hashValue)" } }
}

enum EditorStart: Hashable {
    case blank
    /// the project that was open last
    case last
    case project(id: String)
    indirect case template(ClipTemplate)
    /// a finished clip of the video library, with its project when it has one
    indirect case video(CreatorVideo)
}

/// A large optional value kept beside the struct that names it, so copies of that struct stay small.
@propertyWrapper
struct Boxed<Value: Hashable>: Hashable {
    private enum Held: Hashable { case none; indirect case some(Value) }
    private var held = Held.none
    init(wrappedValue: Value?) { self.wrappedValue = wrappedValue }
    var wrappedValue: Value? {
        get { if case .some(let v) = held { v } else { nil } }
        set { held = newValue.map(Held.some) ?? .none }
    }
}

/// How the studio opens: what the home screen, a template page or a saved style already knows.
struct StudioStart: Hashable {
    enum Mode: String, Codable, Hashable { case brief, reference }
    var mode = Mode.brief
    /// files picked before, as copies inside the app's own folder
    var clips: [URL] = []
    @Boxed var template: ClipTemplate? = nil
    @Boxed var style: StyleProfile? = nil
    /// words already typed into the composer
    var note = ""
    /// whose words those are, "สคริปต์ …"
    var from = ""
    /// the order this clip is for: its brief becomes the note
    var order: String?
}

enum Sheet: Identifiable, Hashable {
    /// `then` runs after signing in
    case signIn
    case waiting
    case topUp
    case checkout(PaymentKind, itemId: String)
    var id: String { switch self { case .signIn: "signIn"; case .waiting: "waiting"; case .topUp: "topUp"; case .checkout(let k, let i): "pay-\(k)-\(i)" } }
}

extension Route {
    /// The screen for an address of the website: shared links, links in server text, notifications.
    static func of(_ url: URL) -> Landing? {
        let p = url.path().split(separator: "/").map(String.init)
        let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
        func query(_ n: String) -> String? { q?.first { $0.name == n }?.value }
        switch (p.first, p.dropFirst().first, p.dropFirst(2).first) {
        case (nil, _, _): return .init(.home)
        case ("jobs", nil, _): return .init(.work)
        case ("jobs", "new", _), ("employer", "jobs", "new"): return .init(.work, .jobNew)
        case ("jobs", let id?, _): return .init(.work, .job(id))
        case ("hire", "services", let id?): return .init(.work, .service(id))
        case ("hire", "creators", let id?): return .init(.work, .creator(id))
        case ("hire", _, _): return .init(.work, side: .hire)
        case ("for-brands", _, _): return .init(.work, .forBrands)
        case ("for-creators", _, _): return .init(.work, .forCreators)
        case ("orders", let id?, _): return .init(.chats, .order(id))
        case ("deal", let t?, _): return .init(.chats, .deal(token: t))
        case ("review", let t?, _): return .init(.chats, .review(token: t))
        case ("m", let h?, _): return .init(.work, .mediaKit(handle: h))
        case ("studio", _, _): return .init(.edity, studio: StudioStart(mode: query("mode") == "reference" ? .reference : .brief, order: query("order")))
        case ("my-styles", _, _): return .init(.home, .myStyles)
        case ("images", _, _): return .init(.home, .images)
        case ("editor", _, _): return .init(.home, cover: .editor(.last))
        case ("templates", nil, _): return query("tab") == "styles" ? .init(.home, .stylePacks) : .init(.home, .templates(category: query("cat")))
        case ("templates", "new", _): return .init(.home, .templateNew)
        case ("templates", let id?, _): return .init(.home, .template(id))
        case ("hub", nil, _): return .init(.me)
        case ("hub", "planner", _): return .init(.me, query("item").map { .plannerItem($0) } ?? .planner)
        case ("hub", "videos", _):
            if let clip = query("clip"), !clip.isEmpty { return .init(.me, query("order").map { .videoFor(clip, order: $0) } ?? .video(clip)) }
            return .init(.me, query("order").map { .videosFor(order: $0) } ?? (query("tab") == "links" ? .videoLinks : .videos))
        case ("hub", "portfolio", _): return .init(.me, query("video").map { .portfolioWith(video: $0) } ?? .portfolio)
        case ("hub", "channel", _): return .init(.me, .channel)
        case ("hub", "profile", _): return .init(.me, .hubProfile)
        case ("hub", "services", "new"): return .init(.me, .serviceEdit(nil))
        case ("hub", "services", let id?): return .init(.me, .serviceEdit(id))
        case ("hub", "services", _): return .init(.me, .services)
        case ("hub", "deals", _): return .init(.me, .deals)
        case ("hub", "mediakit", _): return .init(.me, .kitSettings)
        case ("hub", "finance", _): return .init(.me, .finance)
        case ("hub", "plan", _): return .init(.me, .hubPlan)
        case ("employer", nil, _): return .init(.me, .employer)
        case ("employer", "find", _): return .init(.me, .employerFind)
        case ("employer", "saved", _): return .init(.me, .employerSaved)
        case ("employer", "jobs", _): return .init(.me, .employerJobs)
        case ("employer", "campaigns", _):
            if let id = query("id"), !id.isEmpty { return .init(.me, query("edit") == "1" ? .campaignEdit(id) : .campaign(id)) }
            return .init(.me, query("pack").map { .campaignNew(pack: $0) } ?? (query("new") == "1" ? .campaignNew(pack: nil) : .campaigns))
        case ("employer", "packs", _): return .init(.me, .packs)
        case ("employer", "orders", _): return .init(.me, .employerOrders)
        case ("employer", "plan", _): return .init(.me, .employerPlan)
        case ("employer", "profile", _): return .init(.me, .employerProfile)
        case ("account", "settings", "blocked"): return .init(.me, .accountBlocked)
        case ("account", "settings", _): return .init(.me, .settings)
        case ("account", _, _):
            switch url.fragment() { case "memory": return .init(.me, .memory); case "templates": return .init(.me, .myTemplates); case "orders": return .init(.chats); default: return .init(.me, .credits) }
        case ("terms", _, _): return .init(.me, .terms)
        case ("privacy", _, _): return .init(.me, .privacy)
        #if DEBUG
        case ("gallery", _, _): return .init(.home, .gallery)
        #endif
        default: return nil
        }
    }
}

struct Landing {
    let place: Place
    var route: Route?
    var cover: Cover?
    var side: WorkSide?
    var studio: StudioStart?
    init(_ place: Place, _ route: Route? = nil, cover: Cover? = nil, side: WorkSide? = nil, studio: StudioStart? = nil) { self.place = place; self.route = route; self.cover = cover; self.side = side; self.studio = studio }
}

enum WorkSide: String, Hashable { case take, hire }
