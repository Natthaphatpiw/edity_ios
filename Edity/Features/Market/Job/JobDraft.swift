import Observation
import SwiftUI

/// A post being written: what the person typed, what the AI added, and what is still wrong with it.
@MainActor @Observable
final class JobDraft {
    struct Form: Equatable {
        var brandName = "", goal = CampaignGoal.organic, product = "", sellingPoints = "", bannedClaims = "", mustShow = "", lengthSec = 0
        var title = "", body = "", category = MarketCategory.beauty, platforms: [SocialPlatform] = [.tiktok], referenceUrl = ""
        var monthly = false, budgetMin = 0.0, budgetMax = 0.0, creatorsWanted = 1.0, followerMin = 0.0, due: String? = JobDraft.day(14)
        var usageRights = "", sendsProduct = false, deliverables = "คลิปแนวตั้ง 1 คลิป", evergreen = false, threeHooks = false
        var adDays = 0.0, editableHandoff = false, agreement = ""

        /// the kind of work already says how it is paid; only paid work can also be monthly
        var dealType: DealType { goal == .affiliate ? .affiliate : goal == .barter ? .barter : monthly ? .retainer : .paid }
        var top: Double { budgetMax > 0 ? budgetMax : budgetMin }
        var people: Double { min(50, max(1, creatorsWanted)) }
    }
    enum Spot: String, Hashable { case brandName, product, title, body, deliverables, platforms, referenceUrl, budget, due }

    var f = Form() { didSet { if !bad.isEmpty { recheck(oldValue) } } }
    var bad: [Spot: String] = [:]
    private(set) var ai: SmartBriefDraft?
    private(set) var before: Form?
    private(set) var employer: EmployerProfile?
    private(set) var feePct: Double?

    nonisolated static func day(_ n: Int) -> String { Fmt.day(Fmt.calendar.date(byAdding: .day, value: n, to: .now)!) }

    init(from job: JobPost?) {
        guard let j = job else { return }
        let b = j.brief
        f = Form(goal: j.goal ?? .organic, product: b.product, sellingPoints: b.sellingPoints.joined(separator: "\n"), bannedClaims: b.bannedClaims.joined(separator: "\n"), mustShow: b.mustShow, lengthSec: b.lengthSec, title: j.title, body: j.body, category: j.category, platforms: j.platforms, referenceUrl: j.referenceUrl ?? "", monthly: j.dealType == .retainer, budgetMin: j.budgetMin, budgetMax: j.budgetMax, creatorsWanted: max(1, j.creatorsWanted), followerMin: j.followerMin, due: j.due >= Self.day(0) ? j.due : Self.day(14), usageRights: j.usageRights, sendsProduct: j.sendsProduct, deliverables: j.deliverables.joined(separator: "\n"), evergreen: j.evergreen ?? false, threeHooks: j.threeHooks ?? false, adDays: j.sparkAdsDays ?? 0, editableHandoff: j.editableHandoff ?? false, agreement: j.agreementText ?? "")
    }

    func load() async {
        struct Profile: Decodable { let employer: EmployerProfile? }
        async let p: Profile? = try? API.get("/v1/employer/profile")
        async let s: EmployerPlanState? = try? API.get("/v1/employer/plan")
        await Fees.shared.load()
        employer = await p?.employer
        feePct = await s?.current.buyerFeePct
    }

    var fee: Double { feePct ?? Fees.shared.now.buyerPct }
    /// the most this post can cost, fee included
    var most: Double {
        guard f.top > 0 else { return 0 }
        let each = f.top + (f.editableHandoff ? Fees.shared.now.editableHandoffThb : 0)
        return f.people * (each + (each * fee / 100).rounded())
    }

    func pick(_ goal: CampaignGoal) {
        f.goal = goal
        // a product swap always means sending the product; a clip made for ads is no use without the right to run it
        if goal == .barter { f.sendsProduct = true }
        if goal == .ugcAds, f.adDays == 0 { f.adDays = 30 }
        bad[.budget] = nil
    }

    // MARK: the AI's first draft

    func write() async throws {
        guard trimmed(f.product).count >= 2 else { bad[.product] = "ใส่ชื่อสินค้าก่อน AI จะได้เขียนถูก"; Haptic.failed(); return }
        struct Answer: Decodable { let draft: SmartBriefDraft }
        let a: Answer = try await API.send("POST", "/v1/ai-tools/smart-brief", JSONValue.object([
            "productName": .string(trimmed(f.product)), "goal": .string(f.goal.rawValue), "category": .string(f.category.rawValue), "keyPoints": .string(lines(f.sellingPoints, 20).joined(separator: ", ")),
            "evergreen": .bool(f.evergreen), "threeHooks": .bool(f.threeHooks), "sparkAdsDays": .number(f.adDays), "editableHandoff": .bool(f.editableHandoff),
        ]), timeout: 90)
        before = f
        ai = a.draft
        f.title = String(a.draft.title.prefix(100))
        f.body = String(a.draft.body.prefix(1500))
        if !a.draft.deliverables.isEmpty { f.deliverables = a.draft.deliverables.joined(separator: "\n") }
        bad = [:]
        Haptic.done()
        await Session.shared.refresh()
    }
    func undo() { if let b = before { f = b; before = nil; ai = nil } }

    // MARK: checking and sending

    private func trimmed(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func lines(_ s: String, _ max: Int, _ each: Int = 300) -> [String] { Array(s.split(separator: "\n").map { String(trimmed(String($0)).prefix(each)) }.filter { !$0.isEmpty }.prefix(max)) }
    private var reference: String { let r = trimmed(f.referenceUrl); return r.isEmpty || r.lowercased().hasPrefix("http://") || r.lowercased().hasPrefix("https://") ? r : "https://" + r }

    /// the order of the screen, so the first wrong field is the first one to show
    static let order: [Spot] = [.brandName, .product, .title, .body, .deliverables, .platforms, .referenceUrl, .budget, .due]

    func check() -> Spot? {
        var b: [Spot: String] = [:]
        if employer == nil, trimmed(f.brandName).count < 2 { b[.brandName] = "ใส่ชื่อร้านหรือแบรนด์ อย่างน้อย 2 ตัวอักษร" }
        if trimmed(f.product).count < 2 { b[.product] = "ใส่ชื่อสินค้าหรือบริการ" }
        if trimmed(f.title).count < 8 { b[.title] = "หัวข้อสั้นไป เขียนอย่างน้อย 8 ตัวอักษร ให้รู้ว่าหาครีเอเตอร์ทำอะไร" }
        if trimmed(f.body).count < 20 { b[.body] = "เล่าเพิ่มอีกนิด อย่างน้อย 20 ตัวอักษร" }
        if f.platforms.isEmpty { b[.platforms] = "เลือกอย่างน้อย 1 ช่องทาง" }
        if lines(f.deliverables, 8).isEmpty { b[.deliverables] = "ใส่อย่างน้อย 1 ข้อ" }
        if !reference.isEmpty, reference.wholeMatch(of: /(?i)https?:\/\/[^\s<>"']+\.[^\s<>"']+/) == nil { b[.referenceUrl] = "ลิงก์นี้ใช้ไม่ได้ วางลิงก์คลิปทั้งลิงก์ หรือเว้นว่างไว้" }
        if [DealType.paid, .retainer].contains(f.dealType), f.top <= 0 { b[.budget] = "ใส่งบที่จ่ายได้ต่อครีเอเตอร์ 1 คน" }
        else if f.budgetMax > 0, f.budgetMin > f.budgetMax { b[.budget] = "งบต่ำสุดมากกว่างบสูงสุด สลับตัวเลขให้ถูก" }
        if let d = f.due { if d < Self.day(0) { b[.due] = "วันส่งงานผ่านมาแล้ว เลือกวันใหม่" } } else { b[.due] = "เลือกวันที่ต้องการให้ส่งงาน" }
        bad = b
        return Self.order.first { b[$0] != nil }
    }

    /// a field that was touched loses its message
    private func recheck(_ old: Form) {
        func gone(_ s: Spot, _ same: Bool) { if !same { bad[s] = nil } }
        gone(.brandName, old.brandName == f.brandName); gone(.product, old.product == f.product); gone(.title, old.title == f.title); gone(.body, old.body == f.body); gone(.deliverables, old.deliverables == f.deliverables)
        gone(.platforms, old.platforms == f.platforms); gone(.referenceUrl, old.referenceUrl == f.referenceUrl); gone(.budget, old.budgetMin == f.budgetMin && old.budgetMax == f.budgetMax); gone(.due, old.due == f.due)
    }

    func post() async throws -> JobPost {
        struct Answer: Decodable { let job: JobPost }
        let brief: [String: JSONValue] = ["product": .string(trimmed(f.product)), "sellingPoints": .list(lines(f.sellingPoints, 20).map { .string($0) }), "bannedClaims": .list(lines(f.bannedClaims, 20).map { .string($0) }), "mustShow": .string(trimmed(f.mustShow)), "lengthSec": .number(Double(f.lengthSec)), "extra": ""]
        var body: [String: JSONValue] = [
            "brandName": .string(trimmed(f.brandName)), "title": .string(trimmed(f.title)), "body": .string(trimmed(f.body)), "category": .string(f.category.rawValue), "platforms": .list(f.platforms.map { .string($0.rawValue) }),
            "budgetMin": .number(f.budgetMin), "budgetMax": .number(f.top), "followerMin": .number(f.followerMin), "due": .string(f.due ?? ""), "deliverables": .list(lines(f.deliverables, 8, 120).map { .string($0) }),
            "dealType": .string(f.dealType.rawValue), "creatorsWanted": .number(f.people), "usageRights": .string(trimmed(f.usageRights)), "sendsProduct": .bool(f.sendsProduct), "goal": .string(f.goal.rawValue), "smartBrief": .object(brief),
            "evergreen": .bool(f.evergreen), "threeHooks": .bool(f.threeHooks), "sparkAdsDays": .number(f.adDays), "editableHandoff": .bool(f.editableHandoff), "agreementText": .string(trimmed(f.agreement)),
        ]
        if !reference.isEmpty { body["referenceUrl"] = .string(reference) }
        let a: Answer = try await API.send("POST", "/v1/market/jobs", JSONValue.object(body))
        return a.job
    }
}
