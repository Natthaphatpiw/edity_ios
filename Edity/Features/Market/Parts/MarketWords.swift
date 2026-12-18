import Foundation

// Sentences the market says about a job, an order and a creator, the same on every screen.

/// "เซรั่ม" of "บิวตี้/สกินแคร์": the first word of a category, for a chip
func shortCategory(_ label: String) -> String { label.split(separator: "/").first.map(String.init) ?? label }

/// ad rights in plain words
func adRights(_ days: Double?) -> String {
    switch Int(days ?? 0) { case 0: "ไม่รวมสิทธิ์ยิงแอด"; case 365: "ยิงแอดได้ 1 ปี"; case let d: "ยิงแอดได้ \(d) วัน" }
}

/// the choices a brand has, days
let adRightsDays: [(Double, String)] = [(0, "ไม่ยิงแอด"), (30, "30 วัน"), (90, "90 วัน"), (365, "1 ปี")]

enum Wish {
    static let evergreen = "คลิปใช้ได้นาน"
    static let evergreenSub = "ไม่พูดวันที่หรือโปรที่มีวันหมด คลิปจะไม่ตกรุ่น"
    static let threeHooks = "ขอช่วงเปิดคลิป 3 แบบ"
    static let threeHooksSub = "เนื้อคลิปเดียวกัน เปิดต่างกัน 3 แบบ เอาไปลองยิงแอดดูว่าแบบไหนคนดูต่อ"
}

extension JobPost {
    var isOpen: Bool { status == "open" && !removed }
    /// a product swap or a post on commission has no fee to show
    var budget: String { budgetMax <= 0 ? "ไม่มีค่าจ้างเป็นเงิน" : budgetMin <= 0 ? Fmt.baht(budgetMax) : Fmt.baht(budgetMin, budgetMax) }
    /// the brand asked for the work within 48 hours of posting
    var isRush: Bool {
        guard isOpen, let end = Fmt.date(due), let posted = Fmt.date(createdAt) else { return false }
        return (Fmt.calendar.dateComponents([.day], from: Fmt.calendar.startOfDay(for: posted), to: end).day ?? 9) <= 2
    }
    var isFeatured: Bool { featured ?? false }
    var brief: StructuredBrief { StructuredBrief(smartBrief) }
}

/// an address someone else typed opens only when it is a web address
func safeLink(_ s: String?) -> URL? { s.flatMap { $0.lowercased().hasPrefix("http://") || $0.lowercased().hasPrefix("https://") ? URL(string: $0) : nil } }

/// "tiktok.com/@shop/video/…"
func shortLink(_ u: URL) -> String {
    let path = u.path().hasSuffix("/") ? String(u.path().dropLast()) : u.path(), host = (u.host() ?? "").replacing("www.", with: "", maxReplacements: 1)
    return host + (path.count > 28 ? path.prefix(28) + "…" : path[...])
}

/// The structured part of a brief, kept by the server as a plain object on a job post or a campaign.
struct StructuredBrief: Hashable {
    var product = "", sellingPoints: [String] = [], bannedClaims: [String] = [], mustShow = "", lengthSec = 0, extra = ""

    init() {}
    init(_ v: [String: JSONValue]?) {
        func text(_ k: String) -> String { v?[k]?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "" }
        func list(_ k: String) -> [String] { v?[k]?.list?.compactMap { $0.string?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } ?? [] }
        product = text("product"); sellingPoints = list("sellingPoints"); bannedClaims = list("bannedClaims"); mustShow = text("mustShow"); extra = text("extra")
        lengthSec = Int(max(0, v?["lengthSec"]?.number ?? 0).rounded())
    }

    var isEmpty: Bool { product.isEmpty && sellingPoints.isEmpty && bannedClaims.isEmpty && mustShow.isEmpty && lengthSec == 0 && extra.isEmpty }

    /// the brief as words for the AI that cuts the clip
    func forAI(goal: String, body: String) -> String {
        var l: [String] = []
        if !product.isEmpty { l.append("สินค้า: \(product)") }
        if !sellingPoints.isEmpty { l.append("จุดขายที่ต้องเน้น: \(sellingPoints.joined(separator: ", "))") }
        if !mustShow.isEmpty { l.append("ต้องเห็นในคลิป: \(mustShow)") }
        if !bannedClaims.isEmpty { l.append("ห้ามใช้คำหรือคำอ้างเหล่านี้ในข้อความบนจอ: \(bannedClaims.joined(separator: ", "))") }
        if lengthSec > 0 { l.append("ความยาวประมาณ \(lengthSec) วินาที") }
        if goal == "affiliate" { l.append("ปิดท้ายชวนกดตะกร้า") }
        if goal == "ugc_ads" { l.append("ใช้ยิงแอด เปิดเรื่องให้แรงใน 3 วินาทีแรก") }
        let rest = extra.isEmpty ? String(body.trimmingCharacters(in: .whitespacesAndNewlines).prefix(600)) : extra
        if !rest.isEmpty { l.append(rest) }
        return l.joined(separator: "\n")
    }
}

extension [PlatformStat] {
    /// the channel an employer looks at first: the one with the most followers
    var top: PlatformStat? { self.max { $0.followers < $1.followers } }
}
