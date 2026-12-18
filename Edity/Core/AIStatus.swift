import Foundation
import Observation

/// `GET /v1/ai/status`: what the AI can do now and what typical work costs. Read once per launch.
struct AIStatus: Decodable, Sendable {
    struct Providers: Decodable, Sendable { var gemini: Bool?; var openai: Bool? }
    struct Images: Decodable, Sendable { var search: Bool?; var gemini: Bool?; var openai: Bool? }
    struct Extra: Decodable, Sendable { var base: Double?; var each: Double?; var max: Double? }
    struct Typical: Decodable, Sendable {
        var clip: Double?; var clipWithReference: Double?; var revise: Double?; var image: Double?; var template: Double?
        var tiers: [String: TierTypicalCredits]?
        var pictures: Extra?; var overlays: Extra?
    }
    struct Credits: Decodable, Sendable { var signupBonus: Double?; var proDiscountPct: Double?; var typical: Typical? }
    var configured: Bool?
    var providers: Providers?
    var defaultTier: String?
    var queue: Bool?
    var queueMaxBytes: Double?
    /// calls may name their step, and a request can go on after the app was closed
    var resume: Bool?
    var images: Images?
    var review: String?
    var reviewByTier: [String: String]?
    var credits: Credits?
}

@MainActor @Observable
final class AI {
    static let shared = AI()
    private(set) var status: AIStatus?
    @ObservationIgnored private var asking: Task<Void, Never>?
    func load(force: Bool = false) async {
        // one question at a time: an older answer must not replace a newer one
        while let asking { await asking.value }
        guard force || status == nil else { return }
        let t = Task {
            status = (try? await API.get("/v1/ai/status")) ?? status
            asking = nil
        }
        asking = t
        await t.value
    }
    var bonus: Int? { status?.credits?.signupBonus.flatMap { $0 > 0 ? Int($0) : nil } }
    /// one id for all calls of one clip: the credit history shows them as one line
    nonisolated static func newRun() -> String { "run_" + UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased().prefix(20) }
}

/// what is left to spend, in words the account's state allows
@MainActor func creditLabel(_ u: User) -> String { u.status == "trial" ? "ทดลองใช้ฟรี" : u.status == "suspended" ? "พักการใช้ AI" : "\(Fmt.number(u.credits)) เครดิต" }
