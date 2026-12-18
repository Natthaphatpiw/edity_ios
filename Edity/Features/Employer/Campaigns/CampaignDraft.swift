import Foundation

/// One campaign with its people, as `GET /v1/employer/campaigns/:id` answers it.
struct CampaignDetail: Decodable {
    struct Pack: Decodable, Hashable { var id = "", packId = "", clipsTotal = 0.0, clipsUsed = 0.0; var left: Int { Int(clipsTotal - clipsUsed) } }
    var campaign: Campaign
    var members: [CampaignMember]
    var pack: Pack?

    enum CodingKeys: CodingKey { case campaign, members, pack }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        campaign = try c.decode(Campaign.self, forKey: .campaign)
        members = c.loose(.members) ?? []
        pack = c.loose(.pack)
    }
}

struct PackShelf: ListPage {
    var packs: [UgcPackDef] = [], items: [UgcPackOrder] = []
    var nextCursor: String?
    var total: Double = 0
    enum CodingKeys: CodingKey { case packs, items, nextCursor, total }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        packs = c.loose(.packs) ?? []
        items = c.loose(.items) ?? []
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? Double(items.count)
    }
    func pack(_ o: UgcPackOrder?) -> UgcPackDef? { packs.first { $0.id == o?.packId } }
}

/// what each goal means for the person hiring
let goalHelp: [String: String] = [
    "ugc_ads": "ได้ไฟล์คลิปไปใช้เอง ครีเอเตอร์ไม่ต้องโพสต์ลงช่อง",
    "organic": "ครีเอเตอร์โพสต์ลงช่องของตัวเอง แล้วส่งลิงก์โพสต์ให้",
    "affiliate": "ครีเอเตอร์โพสต์พร้อมปักตะกร้า ค่าคอมมิชชันตั้งใน TikTok Shop เอง",
    "barter": "ให้สินค้าแทนค่าจ้าง จะเพิ่มเงินให้ด้วยก็ได้",
]

func adDaysLabel(_ d: Double) -> String { adRightsDays.first { $0.0 == d }?.1 ?? "\(Int(d)) วัน" }

/// what the employer pays for one creator, the same sum the server makes
struct CampaignCost {
    let price, handoff, fee: Double
    var total: Double { price + handoff + fee }
    @MainActor init(_ price: Double, handoff: Bool, feePct: Double) {
        self.price = price
        self.handoff = handoff ? Fees.shared.now.editableHandoffThb : 0
        fee = ((price + self.handoff) * feePct / 100).rounded()
    }
}

/// What the form holds. A number of 0 is an empty field.
struct CampaignDraft: Equatable {
    var title = "", goal = CampaignGoal.ugcAds, brandName = "", category = MarketCategory.beauty, platforms: [SocialPlatform] = [.tiktok]
    var product = ""
    /// one selling point, or one banned claim, per line
    var points = "", banned = ""
    var mustShow = "", lengthSec = 0.0, extra = ""
    var budget = 0.0, wanted = 3.0, days = 7.0
    var evergreen = false, threeHooks = false, sparkAdsDays = 0.0, editableHandoff = false, sendsProduct = false
    var agreementText = "", publish = true

    init(category: MarketCategory? = nil, pack: UgcPackDef? = nil, clips: Double? = nil) {
        if let category { self.category = category }
        guard let pack else { return }
        budget = pack.creatorThb; wanted = clips ?? pack.clips; sparkAdsDays = pack.adDays; editableHandoff = pack.editableHandoff
    }

    init(_ c: Campaign) {
        let b = StructuredBrief(c.brief)
        title = c.title; goal = c.goal; brandName = c.brandName; category = c.category; platforms = c.platforms
        product = b.product.isEmpty ? c.productName : b.product
        points = b.sellingPoints.joined(separator: "\n"); banned = b.bannedClaims.joined(separator: "\n")
        mustShow = b.mustShow; lengthSec = Double(b.lengthSec); extra = b.extra
        budget = c.budgetPerCreator; wanted = c.creatorsWanted; days = c.days
        evergreen = c.evergreen; threeHooks = c.threeHooks; sparkAdsDays = c.sparkAdsDays; editableHandoff = c.editableHandoff; sendsProduct = c.sendsProduct
        agreementText = c.agreementText
    }

    /// the lines of a box as a list, without the dashes people type before them
    static func lines(_ s: String) -> [String] {
        Array(s.split(whereSeparator: \.isNewline).map { $0.trimmingPrefix(/\s*[-•*]\s*/).trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.prefix(20))
    }

    /// the body of POST /campaigns and PATCH /campaigns/:id
    var body: [String: JSONValue] {
        func clean(_ s: String) -> JSONValue { .string(s.trimmingCharacters(in: .whitespacesAndNewlines)) }
        func list(_ s: String) -> JSONValue { .list(Self.lines(s).map { .string($0) }) }
        var b: [String: JSONValue] = [
            "title": clean(title), "goal": .string(goal.rawValue), "productName": clean(product), "category": .string(category.rawValue),
            "platforms": .list(platforms.map { .string($0.rawValue) }),
            "brief": ["product": clean(product), "sellingPoints": list(points), "bannedClaims": list(banned), "mustShow": clean(mustShow), "lengthSec": .number(lengthSec), "extra": clean(extra)],
            "budgetPerCreator": .number(budget), "creatorsWanted": .number(max(1, wanted)), "days": .number(days > 0 ? days : 7),
            "evergreen": .bool(evergreen), "threeHooks": .bool(threeHooks), "sparkAdsDays": .number(sparkAdsDays), "editableHandoff": .bool(editableHandoff), "sendsProduct": .bool(sendsProduct),
            "agreementText": clean(agreementText),
        ]
        if !brandName.trimmingCharacters(in: .whitespaces).isEmpty { b["brandName"] = clean(brandName) }
        return b
    }

    enum Part: Hashable, CaseIterable {
        case product, title, platforms, points, budget, wanted, days
        /// which step of the form it is on
        var step: Int { switch self { case .product, .title, .platforms: 0; case .points: 1; case .budget, .wanted, .days: 2 } }
    }

    /// what is still wrong, by field; a pack fixes the price and the number of people itself
    func problems(max most: Double, pack: Bool) -> [Part: String] {
        var e: [Part: String] = [:]
        func short(_ s: String, _ n: Int) -> Bool { s.trimmingCharacters(in: .whitespacesAndNewlines).count < n }
        if short(title, 4) { e[.title] = "ใส่ชื่อแคมเปญอย่างน้อย 4 ตัวอักษร" }
        if short(product, 2) { e[.product] = "ใส่ชื่อสินค้า" }
        if platforms.isEmpty { e[.platforms] = "เลือกอย่างน้อย 1 ช่องทาง" }
        if Self.lines(points).isEmpty { e[.points] = "บอกจุดขายอย่างน้อย 1 ข้อ ครีเอเตอร์จะได้รู้ว่าต้องพูดอะไร" }
        if !pack {
            if goal != .barter, budget < 300 { e[.budget] = "ค่าจ้างต่อคนอย่างน้อย 300 บาท" }
            if budget > 1_000_000 { e[.budget] = "ค่าจ้างต่อคนไม่เกิน 1,000,000 บาท" }
            if wanted < 1 { e[.wanted] = "ใส่จำนวนอย่างน้อย 1 คน" } else if wanted > most { e[.wanted] = "แพ็กเกจของคุณมีครีเอเตอร์ได้ไม่เกิน \(Int(most)) คนต่อแคมเปญ" }
        }
        if days < 1 || days > 60 { e[.days] = "ใส่จำนวนวันระหว่าง 1 ถึง 60" }
        return e
    }
}
