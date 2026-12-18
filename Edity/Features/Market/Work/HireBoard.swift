import Observation
import SwiftUI

/// What an employer is looking for, and the answer: packages with a price, or people.
@MainActor @Observable
final class HireBoard {
    enum What: Hashable { case services, people }

    var what = What.services
    var q = ""
    var filter = HireFilter()
    let services = Pages<Paged<ServiceCard>>("/v1/market/services", ["sort": "recommended"])
    let people = Pages<Paged<CreatorCard>>("/v1/market/creators", ["sort": "recommended"])

    struct Key: Hashable { let what: What; let q: String; let filter: HireFilter }
    var key: Key { Key(what: what, q: q.trimmingCharacters(in: .whitespaces), filter: filter) }

    /// how many fit; nil while nothing is known yet
    var found: Int? { what == .services ? services.value.map { Int($0.total) } : people.value.map { Int($0.total) } }

    func look() async {
        ask()
        if what == .services { await services.load() } else { await people.load() }
    }
    private func ask() {
        let k = key, query = k.filter.query(k.what).merging(["q": k.q]) { $1 }
        if k.what == .services { services.ask(query) } else { people.ask(query) }
    }

    /// the other side of the directory; its list reads itself as it appears
    func turn(to w: What) {
        what = w
        // each side has its own ways to sort
        filter.sort = "recommended"; filter.minFollowers = 0; filter.maxPrice = 0
        ask()
        if w == .services { services.reset() } else { people.reset() }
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
