import Foundation

/// A service as its form holds it, with the same limits the server checks.
struct ServiceDraft: Equatable {
    struct Pack: Identifiable, Equatable {
        let id = UUID()
        var name: String, description = "", price = 0.0, days = 7.0, revisions = 1.0, deliverables = [""], usageRights = ""
        var priceOk: Bool { price >= 100 && price <= 1_000_000 }
        var lines: [String] { deliverables.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } }
        static func == (a: Pack, b: Pack) -> Bool { a.name == b.name && a.description == b.description && a.price == b.price && a.days == b.days && a.revisions == b.revisions && a.deliverables == b.deliverables && a.usageRights == b.usageRights }
    }
    struct Question: Identifiable, Equatable { let id = UUID(); var q = "", a = ""; static func == (a: Question, b: Question) -> Bool { a.q == b.q && a.a == b.a } }

    private static let names = ["เริ่มต้น", "มาตรฐาน", "จัดเต็ม"]
    static func empty(_ i: Int) -> Pack { Pack(name: names[min(i, 2)]) }

    var title = "", cover = "", description = ""
    var category = MarketCategory.beauty
    var platforms: [SocialPlatform] = []
    var packages = [empty(0)]
    var faq: [Question] = []

    /// a new service starts from the profile's first category and channel
    init(_ s: CreatorService?, _ p: HubProfile) {
        guard let s else {
            if let c = p.creator?.categories.first { category = c }
            platforms = (p.creator?.platforms.prefix(1)).map { $0.map(\.platform) } ?? []
            return
        }
        title = s.title; cover = s.cover; description = s.description; category = s.category; platforms = s.platforms
        packages = s.packages.map { Pack(name: $0.name, description: $0.description, price: $0.price, days: $0.days, revisions: $0.revisions, deliverables: $0.deliverables.isEmpty ? [""] : $0.deliverables, usageRights: $0.usageRights) }
        faq = s.faq.map { Question(q: $0.q, a: $0.a) }
    }

    static func length(_ s: String) -> Int { s.trimmingCharacters(in: .whitespacesAndNewlines).length }

    /// what stops this form from being saved, in the order the fields appear
    var problems: [String] {
        var out: [String] = []
        if Self.length(title) < 8 { out.append("ชื่อบริการอย่างน้อย 8 ตัวอักษร") }
        if platforms.isEmpty { out.append("เลือกช่องทางที่จะลงงานอย่างน้อยหนึ่งที่") }
        if Self.length(description) < 30 { out.append("รายละเอียดบริการอย่างน้อย 30 ตัวอักษร") }
        for (i, p) in packages.enumerated() {
            if !p.priceOk { out.append("แพ็กเกจ \(i + 1): ราคา 100 ถึง 1,000,000 บาท") }
            if p.lines.isEmpty { out.append("แพ็กเกจ \(i + 1): บอกว่าลูกค้าได้อะไรอย่างน้อยหนึ่งข้อ") }
        }
        return out
    }

    func body(publish: Bool) -> JSONValue {
        var b: [String: JSONValue] = [
            "title": .string(title), "category": .string(category.rawValue), "platforms": .list(platforms.map { .string($0.rawValue) }), "cover": .string(cover), "description": .string(description),
            "packages": .list(packages.map { ["name": .string($0.name), "description": .string($0.description), "price": .number($0.price), "days": .number($0.days > 0 ? $0.days : 7), "revisions": .number($0.revisions), "deliverables": .list($0.lines.map { .string($0) }), "usageRights": .string($0.usageRights)] }),
            "faq": .list(faq.filter { Self.length($0.q) > 0 && Self.length($0.a) > 0 }.map { ["q": .string($0.q), "a": .string($0.a)] }),
        ]
        if publish { b["publish"] = true }
        return .object(b)
    }

    /// three sizes of the same job, priced by Edity's formula from the biggest channel on the profile
    func threePacks(_ p: HubProfile) async throws -> [Pack] {
        let mine = p.creator?.platforms ?? []
        let r = try await Coach.ask(niche: Labels.marketCategories[category], followers: mine.map(\.followers).max() ?? 0, avgViews: mine.map(\.avgViews).max() ?? 0, useAi: false).rateCard
        let place = platforms.first.map { Labels.platforms[$0] } ?? "ช่องของฉัน"
        var a = Self.empty(0), b = Self.empty(1), c = Self.empty(2)
        a.price = r.ugc; a.deliverables = ["คลิปแนวตั้ง 1 คลิป ส่งเป็นไฟล์ให้แบรนด์ลงเอง"]; a.usageRights = "ไม่รวม"; a.description = "ได้คลิปไปลงช่องของแบรนด์เอง"
        b.price = r.organic; b.deliverables = ["คลิปแนวตั้ง 1 คลิป ลงใน \(place)"]; b.usageRights = "ไม่รวม"; b.description = "รีวิวให้คนดูในช่องของฉันเห็น"
        c.price = r.threeHooksBundle + r.sparkAds30d; c.days = 10; c.revisions = 2; c.deliverables = ["คลิปแนวตั้ง 1 คลิป ลงใน \(place)", "ช่วงเปิดคลิป 3 แบบให้เลือกใช้"]; c.usageRights = "ยิงโฆษณาได้ 30 วัน"; c.description = "สำหรับแบรนด์ที่จะยิงโฆษณาต่อ"
        return [a, b, c]
    }
}
