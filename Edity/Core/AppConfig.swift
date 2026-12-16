import Foundation
import Observation

/// What the owner can change without a release (`GET /v1/app/config`). A server without the call means the defaults.
@MainActor @Observable
final class AppConfig {
    static let shared = AppConfig()

    struct Values: Codable {
        struct Google: Codable { var webClientId: String?; var iosClientId: String? }
        struct Features: Codable { var payments: Bool?; var apple: Bool?; var push: Bool?; var styles: Bool?; var digitalSales: Bool? }
        struct Uploads: Codable { var ready: Bool?; var access: String?; var prefix: String?; var maxBytes: Double? }
        var update: String?
        var storeUrl: String?
        var message: String?
        var supportUrl: String?
        var google: Google?
        var features: Features?
        var uploads: Uploads?
    }

    private(set) var values = Values()

    var mustUpdate: Bool { values.update == "required" }
    var notice: String? { values.message.flatMap { $0.isEmpty ? nil : $0 } }
    /// anything can be bought at all
    var payments: Bool { values.features?.payments ?? false }
    /// credits, Pro, paid templates, style packs, boosts (the stores call these digital goods)
    var digitalSales: Bool { payments && (values.features?.digitalSales ?? true) }
    var googleClientId: String? { values.google?.iosClientId.flatMap { $0.isEmpty ? nil : $0 } }
    var apple: Bool { values.features?.apple ?? false }

    func load() async {
        if let v: Values = try? await API.get("/v1/app/config", ["platform": "ios", "version": API.version]) { values = v; return }
        // older server: the price list still says whether paying is open
        if let c: PaymentCatalog = try? await API.get("/v1/payments/catalog") { values.features = .init(payments: c.mode != "closed") }
    }
}
