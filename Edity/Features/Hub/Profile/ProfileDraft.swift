import Foundation

/// The creator profile as the form holds it.
struct ProfileDraft: Equatable {
    var name = "", handle = "", avatar = "", tagline = "", bio = "", city = ""
    var categories: [MarketCategory] = []
    var styles: [ContentStyle] = []
    var platforms: [PlatformStat] = []
    var femalePct: Double?
    var ages: [AgeGroup] = []
    var audienceNote = ""
    var dealTypes: [DealType] = []
    var rateFrom = 0.0
    var availability = "open"
    var line = "", phone = "", email = ""

    init() {}
    /// a profile not started yet takes the name and picture of the account
    init(_ p: HubProfile, user: User?) {
        let c = p.creator
        name = c?.name ?? user?.name ?? ""; handle = c?.handle ?? ""; avatar = c.map { $0.avatar ?? "" } ?? user?.image ?? ""
        tagline = c?.tagline ?? ""; bio = c?.bio ?? ""; city = c?.city ?? ""
        categories = c?.categories ?? []; styles = c?.styles ?? []; platforms = c?.platforms ?? []
        femalePct = c?.audience.femalePct; ages = c?.audience.ages ?? []; audienceNote = c?.audience.note ?? ""
        dealTypes = c?.dealTypes ?? []; rateFrom = c?.rateFrom ?? 0; availability = c.map { "\($0.availability)" } ?? "open"
        line = p.contact.line; phone = p.contact.phone; email = p.contact.email
    }

    private static func clean(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// the same rule the server applies, so the checklist is right before saving
    var missing: [String] {
        var m: [String] = []
        if Self.clean(name).count < 2 { m.append("name") }
        if Self.clean(bio).count < 40 { m.append("bio") }
        if categories.isEmpty { m.append("categories") }
        if platforms.isEmpty { m.append("platforms") }
        return m
    }

    var niche: String { categories.map { Labels.marketCategories[$0] }.joined(separator: " และ ") }
    var style: String { styles.map { Labels.contentStyles[$0] }.joined(separator: ", ") }
    var followers: Double { platforms.map(\.followers).max() ?? 0 }
    var avgViews: Double { platforms.map(\.avgViews).max() ?? 0 }

    func body(publish: Bool?) -> JSONValue {
        func texts(_ l: [some LooseText]) -> JSONValue { .list(l.map { .string($0.rawValue) }) }
        var b: [String: JSONValue] = [
            "name": .string(name), "avatar": .string(avatar), "tagline": .string(tagline), "bio": .string(bio), "city": .string(city),
            "categories": texts(categories), "styles": texts(styles), "dealTypes": texts(dealTypes), "rateFrom": .number(rateFrom), "availability": .string(availability),
            "platforms": .list(platforms.map { p in
                let u = Self.clean(p.url ?? "")
                return ["platform": .string(p.platform.rawValue), "followers": .number(p.followers), "avgViews": .number(p.avgViews), "url": .string(u.isEmpty || u.contains("://") ? u : "https://" + u)]
            }),
            "audience": ["femalePct": femalePct.map { .number($0) } ?? .null, "ages": texts(ages), "note": .string(audienceNote)],
            "contact": ["line": .string(line), "phone": .string(phone), "email": .string(email)],
        ]
        if !handle.isEmpty { b["handle"] = .string(handle) }
        if let publish { b["publish"] = .bool(publish) }
        return .object(b)
    }
}
