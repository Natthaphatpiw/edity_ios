import Observation
import SwiftUI

/// A post being written: what the person typed, the pictures, what the AI added, and what is still wrong with it.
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

    /// what was said after the button was pressed follows the typing until it is right
    var f = Form() { didSet { if !bad.isEmpty { let now = problems; bad = bad.reduce(into: [:]) { $0[$1.key] = now[$1.key] } } } }
    var bad: [Spot: String] = [:]
    /// shown at once and sent while the person writes on
    var pictures: [PostPicture] = []
    static let maxPictures = 4
    private(set) var ai: SmartBriefDraft?
    /// the AI took the fields out of an old post; what that did not say is still to be filled in
    private(set) var read = false
    private(set) var before: Form?
    private(set) var employer: EmployerProfile?
    /// whether there is an employer's name to post under is known
    private(set) var loaded = false
    private(set) var feePct: Double?

    nonisolated static func day(_ n: Int) -> String { Fmt.day(Fmt.calendar.date(byAdding: .day, value: n, to: .now)!) }

    init(from job: JobPost?) {
        guard let j = job else { return }
        pictures = j.images.map(PostPicture.init(sent:))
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
        loaded = true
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
        guard trimmed(f.product).count >= 2 else { bad[.product] = "ใส่ชื่อสินค้าก่อน AI จะได้เขียนถูก"; Haptic.failed(); throw Unready() }
        struct Answer: Decodable { let draft: SmartBriefDraft }
        let a: Answer = try await API.send("POST", "/v1/ai-tools/smart-brief", JSONValue.object([
            "productName": .string(trimmed(f.product)), "goal": .string(f.goal.rawValue), "category": .string(f.category.rawValue), "keyPoints": .string(lines(f.sellingPoints, 20).joined(separator: ", ")),
            "evergreen": .bool(f.evergreen), "threeHooks": .bool(f.threeHooks), "sparkAdsDays": .number(f.adDays), "editableHandoff": .bool(f.editableHandoff),
        ]), timeout: 90)
        before = f
        read = false
        ai = a.draft
        f.title = a.draft.title.cut(100)
        f.body = a.draft.body.cut(1500)
        if !a.draft.deliverables.isEmpty { f.deliverables = a.draft.deliverables.joined(separator: "\n") }
        bad = [:]
        Haptic.done()
        await Session.shared.refresh()
    }
    func undo() { if let b = before { f = b; before = nil; ai = nil; read = false } }

    /// an old post, read into the fields. What its text did not say stays as it was
    func fill(from d: JobTextDraft) {
        before = f
        ai = nil
        read = true
        var n = f
        if !d.title.isEmpty { n.title = d.title.cut(100) }
        if !d.body.isEmpty { n.body = d.body.cut(1500) }
        if let c = d.category { n.category = c }
        if !d.platforms.isEmpty { n.platforms = d.platforms }
        if !d.deliverables.isEmpty { n.deliverables = d.deliverables.joined(separator: "\n") }
        if let b = d.budgetMin, b > 0 { n.budgetMin = b }
        if let b = d.budgetMax, b > 0 { n.budgetMax = b }
        if let w = d.creatorsWanted, w >= 1 { n.creatorsWanted = w }
        if let m = d.followerMin, m > 0 { n.followerMin = m }
        if let day = d.due, day >= Self.day(0) { n.due = day }
        if d.dealType == .affiliate { n.goal = .affiliate } else if d.dealType == .barter { n.goal = .barter }
        n.monthly = d.dealType == .retainer
        n.sendsProduct = d.dealType == .barter || (d.sendsProduct ?? n.sendsProduct)
        f = n
        bad = [:]
    }

    // MARK: the pictures

    var room: Int { Self.maxPictures - pictures.count }
    func add(_ files: [MediaFile]) {
        for f in files { if room > 0 { pictures.append(PostPicture(f)) } else { MediaFile.discard(f) } }
    }
    func drop(_ p: PostPicture) { pictures.removeAll { $0.id == p.id } }
    /// why the post has to wait for its pictures
    var waiting: String? {
        pictures.contains { $0.sending } ? "รูปยังอัปโหลดไม่เสร็จ รอสักครู่แล้วกดอีกครั้ง" : pictures.contains { $0.problem != nil } ? "มีรูปที่อัปโหลดไม่สำเร็จ กดลองใหม่หรือเอารูปนั้นออก" : nil
    }

    /// the post as creators will see it
    var preview: JobPost {
        var j = JobPost()
        j.id = "preview"
        j.brandName = employer?.name ?? (trimmed(f.brandName).isEmpty ? "ชื่อร้านหรือแบรนด์" : trimmed(f.brandName))
        if let e = employer { j.employer = JobPostEmployer(id: e.id, name: e.name, verified: e.verified, kind: e.kind, logo: e.logo) }
        j.title = trimmed(f.title).isEmpty ? "หัวข้อประกาศ" : trimmed(f.title)
        j.body = trimmed(f.body).isEmpty ? "รายละเอียดที่คุณเขียนจะขึ้นตรงนี้" : trimmed(f.body)
        j.category = f.category; j.platforms = f.platforms; j.budgetMin = f.budgetMin; j.budgetMax = f.top; j.followerMin = f.followerMin
        j.due = f.due ?? ""; j.status = "open"; j.createdAt = Self.day(0); j.dealType = f.dealType; j.creatorsWanted = f.people
        j.sendsProduct = f.sendsProduct; j.goal = f.goal; j.sparkAdsDays = f.adDays
        return j
    }

    // MARK: checking and sending

    func trimmed(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
    func lines(_ s: String, _ max: Int, _ each: Int = 300) -> [String] { Array(s.split(separator: "\n").map { trimmed(String($0)).cut(each) }.filter { !$0.isEmpty }.prefix(max)) }
    private var reference: String { let r = trimmed(f.referenceUrl); return r.isEmpty || r.lowercased().hasPrefix("http://") || r.lowercased().hasPrefix("https://") ? r : "https://" + r }

    /// the order of the screen, so the first wrong field is the first one to show
    static let order: [Spot] = [.brandName, .title, .body, .product, .budget, .due, .platforms, .deliverables, .referenceUrl]

    var problems: [Spot: String] {
        var b: [Spot: String] = [:]
        if employer == nil, trimmed(f.brandName).count < 2 { b[.brandName] = "ใส่ชื่อร้านหรือแบรนด์ อย่างน้อย 2 ตัวอักษร" }
        if trimmed(f.product).count < 2 { b[.product] = "ใส่ชื่อสินค้าหรือบริการ" }
        b[.title] = Check.tooShort(f.title, 8)
        b[.body] = Check.tooShort(f.body, 20)
        if f.platforms.isEmpty { b[.platforms] = "เลือกอย่างน้อย 1 ช่องทาง" }
        if lines(f.deliverables, 8).isEmpty { b[.deliverables] = "ใส่อย่างน้อย 1 ข้อ" }
        if !reference.isEmpty, reference.wholeMatch(of: /(?i)https?:\/\/[^\s<>"']+\.[^\s<>"']+/) == nil { b[.referenceUrl] = "ลิงก์นี้ใช้ไม่ได้ วางลิงก์คลิปทั้งลิงก์ หรือเว้นว่างไว้" }
        if [DealType.paid, .retainer].contains(f.dealType), f.top <= 0 { b[.budget] = "ใส่งบที่จ่ายได้ต่อครีเอเตอร์ 1 คน" }
        else if f.budgetMax > 0, f.budgetMin > f.budgetMax { b[.budget] = "งบต่ำสุดมากกว่างบสูงสุด สลับตัวเลขให้ถูก" }
        if let d = f.due { if d < Self.day(0) { b[.due] = "วันส่งงานผ่านมาแล้ว เลือกวันใหม่" } } else { b[.due] = "เลือกวันที่ต้องการให้ส่งงาน" }
        return b
    }
    func check() -> Spot? { bad = problems; return Self.order.first { bad[$0] != nil } }

    func post() async throws -> JobPost {
        struct Answer: Decodable { let job: JobPost }
        let brief: [String: JSONValue] = ["product": .string(trimmed(f.product)), "sellingPoints": .list(lines(f.sellingPoints, 20).map { .string($0) }), "bannedClaims": .list(lines(f.bannedClaims, 20).map { .string($0) }), "mustShow": .string(trimmed(f.mustShow)), "lengthSec": .number(Double(f.lengthSec)), "extra": ""]
        var body: [String: JSONValue] = [
            "brandName": .string(trimmed(f.brandName)), "title": .string(trimmed(f.title)), "body": .string(trimmed(f.body)), "category": .string(f.category.rawValue), "platforms": .list(f.platforms.map { .string($0.rawValue) }),
            "budgetMin": .number(f.budgetMin), "budgetMax": .number(f.top), "followerMin": .number(f.followerMin), "due": .string(f.due ?? ""), "deliverables": .list(lines(f.deliverables, 8, 120).map { .string($0) }),
            "dealType": .string(f.dealType.rawValue), "creatorsWanted": .number(f.people), "usageRights": .string(trimmed(f.usageRights)), "sendsProduct": .bool(f.sendsProduct), "goal": .string(f.goal.rawValue), "smartBrief": .object(brief),
            "evergreen": .bool(f.evergreen), "threeHooks": .bool(f.threeHooks), "sparkAdsDays": .number(f.adDays), "editableHandoff": .bool(f.editableHandoff), "agreementText": .string(trimmed(f.agreement)),
            "images": .list(pictures.compactMap { $0.address.map { .string($0) } }),
        ]
        if !reference.isEmpty { body["referenceUrl"] = .string(reference) }
        let a: Answer = try await API.send("POST", "/v1/market/jobs", JSONValue.object(body))
        return a.job
    }
}
