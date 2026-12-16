import SwiftUI

/// What narrows the list of creators; every part can be taken off on its own.
struct CreatorFilter: Equatable {
    var category = "", platform = "", style = "", deal = "", followers = "", price = ""
    var openOnly = false

    static let followerSteps = [("", "ผู้ติดตามทุกขนาด"), ("1000", "1 พันขึ้นไป"), ("10000", "1 หมื่นขึ้นไป"), ("50000", "5 หมื่นขึ้นไป"), ("100000", "1 แสนขึ้นไป")]
    static let priceSteps = [("", "ทุกราคา"), ("1000", "ไม่เกิน ฿1,000"), ("3000", "ไม่เกิน ฿3,000"), ("5000", "ไม่เกิน ฿5,000"), ("10000", "ไม่เกิน ฿10,000")]
    static let sorts = [("recommended", "เรียงตามแนะนำ"), ("followers", "ผู้ติดตามมากสุด"), ("rating", "คะแนนรีวิวสูงสุด"), ("price_asc", "ราคาเริ่มต้นต่ำสุด"), ("new", "เปิดโปรไฟล์ล่าสุด")]

    struct Active: Identifiable { let id: String; let label: String; let clear: (inout CreatorFilter) -> Void }
    var active: [Active] {
        var a: [Active] = []
        if !category.isEmpty { a.append(.init(id: "category", label: Labels.marketCategories[category]) { $0.category = "" }) }
        if !platform.isEmpty { a.append(.init(id: "platform", label: Labels.platforms[platform]) { $0.platform = "" }) }
        if !style.isEmpty { a.append(.init(id: "style", label: Labels.contentStyles[style]) { $0.style = "" }) }
        if !deal.isEmpty { a.append(.init(id: "deal", label: Labels.dealTypes[deal]) { $0.deal = "" }) }
        if !followers.isEmpty { a.append(.init(id: "followers", label: "ผู้ติดตาม \(Self.name(Self.followerSteps, followers))") { $0.followers = "" }) }
        if !price.isEmpty { a.append(.init(id: "price", label: "ราคาเริ่มต้น\(Self.name(Self.priceSteps, price))") { $0.price = "" }) }
        if openOnly { a.append(.init(id: "open", label: "รับงานอยู่เท่านั้น") { $0.openOnly = false }) }
        return a
    }
    private static func name(_ steps: [(String, String)], _ v: String) -> String { steps.first { $0.0 == v }?.1 ?? v }

    func query(_ words: String, _ sort: String) -> [String: String?] {
        ["sort": sort, "q": words, "category": category, "platform": platform, "style": style, "deal": deal, "minFollowers": followers, "maxPrice": price, "open": openOnly ? "1" : nil]
    }
}

struct CreatorFilterSheet: View {
    @Binding var filter: CreatorFilter
    let found: Int?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel("ตัวกรอง") {
            MenuInput("หมวดสินค้า", anyOr("ทุกหมวด", Labels.marketCategories), value: $filter.category)
            MenuInput("ช่องทาง", anyOr("ทุกช่องทาง", Labels.platforms), value: $filter.platform)
            MenuInput("สไตล์คลิป", anyOr("ทุกสไตล์คลิป", Labels.contentStyles), value: $filter.style)
            MenuInput("รูปแบบค่าตอบแทน", anyOr("ทุกค่าตอบแทน", Labels.dealTypes), value: $filter.deal)
            MenuInput("ผู้ติดตามขั้นต่ำ", CreatorFilter.followerSteps, value: $filter.followers)
            MenuInput("ราคาเริ่มต้นไม่เกิน", CreatorFilter.priceSteps, value: $filter.price)
            SwitchRow("รับงานอยู่เท่านั้น", on: $filter.openOnly)
            Button(found.map { "ดูรายชื่อ \($0) คน" } ?? "ดูรายชื่อ") { dismiss() }.buttonStyle(.inkLarge)
            if !filter.active.isEmpty { Button("ล้างตัวกรอง") { filter = CreatorFilter() }.buttonStyle(.lineLarge) }
        }
    }
}
