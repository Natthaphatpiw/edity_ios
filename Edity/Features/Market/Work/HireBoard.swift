import Observation
import SwiftUI

/// What an employer is looking for, and the answer: packages with a price, or people.
@MainActor @Observable
final class HireBoard {
    enum What: Hashable { case services, people }
    enum Found { case services([ServiceCard], Int), people([CreatorCard], Int)
        var total: Int { switch self { case .services(_, let n), .people(_, let n): n } } }

    var what = What.services
    var q = ""
    var filter = HireFilter()
    let list = Loader<Found> { let p: Paged<ServiceCard> = try await API.get("/v1/market/services", ["sort": "recommended"]); return .services(p.items, Int(p.total)) }

    struct Key: Hashable { let what: What; let q: String; let filter: HireFilter }
    var key: Key { Key(what: what, q: q.trimmingCharacters(in: .whitespaces), filter: filter) }

    func look() async {
        let k = key
        list.fetch = {
            let query = k.filter.query(k.what).merging(["q": k.q]) { $1 }
            if k.what == .services { let p: Paged<ServiceCard> = try await API.get("/v1/market/services", query); return .services(p.items, Int(p.total)) }
            let p: Paged<CreatorCard> = try await API.get("/v1/market/creators", query)
            return .people(p.items, Int(p.total))
        }
        await list.load()
    }
}

struct HireFilter: Hashable {
    var category = "", platform = "", sort = "recommended", style = "", deal = ""
    var minFollowers = 0, maxPrice = 0
    var verified = false, open = false

    func count(_ what: HireBoard.What) -> Int {
        [!category.isEmpty, !platform.isEmpty, minFollowers > 0, maxPrice > 0, verified, what == .people && !style.isEmpty, what == .people && !deal.isEmpty, what == .people && open].filter { $0 }.count
    }
    mutating func clear() { let s = sort; self = .init(); sort = s }

    func query(_ what: HireBoard.What) -> [String: String?] {
        var q: [String: String?] = ["sort": sort, "category": category, "platform": platform, "minFollowers": minFollowers > 0 ? "\(minFollowers)" : nil, "maxPrice": maxPrice > 0 ? "\(maxPrice)" : nil, "verified": verified ? "1" : nil]
        if what == .people { q["style"] = style; q["deal"] = deal; q["open"] = open ? "1" : nil }
        return q
    }

    static func sorts(_ what: HireBoard.What) -> [(String, String)] {
        what == .services ? [("recommended", "แนะนำ"), ("rating", "คะแนนสูงสุด"), ("orders", "จ้างบ่อยสุด"), ("price_asc", "ราคาต่ำไปสูง"), ("price_desc", "ราคาสูงไปต่ำ")]
            : [("recommended", "แนะนำ"), ("followers", "ผู้ติดตามมากสุด"), ("rating", "คะแนนรีวิวสูงสุด"), ("price_asc", "ราคาเริ่มต้นต่ำสุด"), ("new", "เปิดโปรไฟล์ล่าสุด")]
    }
    static func followers(_ what: HireBoard.What) -> [(Int, String)] { [(0, "ทุกขนาด")] + (what == .people ? [(1_000, "1 พันขึ้นไป")] : []) + [(10_000, "1 หมื่นขึ้นไป"), (50_000, "5 หมื่นขึ้นไป"), (100_000, "1 แสนขึ้นไป")] }
    static func prices(_ what: HireBoard.What) -> [(Int, String)] { [(0, "ทุกงบ")] + (what == .people ? [1_000, 3_000, 5_000, 10_000] : [1_500, 3_000, 6_000]).map { ($0, "ไม่เกิน \(Fmt.baht(Double($0)))") } }
}
