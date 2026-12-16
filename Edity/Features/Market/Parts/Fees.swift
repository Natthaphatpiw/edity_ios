import Foundation
import Observation

/// Percentages and hours of Safe Pay. The server's numbers win (`GET /v1/market/meta`); these are what it answers today.
@MainActor @Observable
final class Fees {
    static let shared = Fees()
    private(set) var now = Values()
    @ObservationIgnored private var asked = false

    struct Values: Decodable {
        var buyerPct = 5.0, buyerProPct = 2.5, creatorPct = 10.0, creatorProPct = 5.0, byocPct = 2.0, autoApproveHours = 72.0, stylePackPct = 25.0
        /// an editable project with the clip: what the buyer adds, and the creator's part of it
        var editableHandoffThb = 300.0, editableHandoffCreatorThb = 200.0
    }
    private struct Meta: Decodable { let fees: Part }
    private struct Part: Decodable { var buyerPct, buyerProPct, creatorPct, creatorProPct, byocPct, autoApproveHours, stylePackPct, editableHandoffThb, editableHandoffCreatorThb: Double? }

    func load() async {
        guard !asked else { return }
        asked = true
        guard let f = (try? await API.get("/v1/market/meta") as Meta)?.fees else { asked = false; return }
        var v = Values()
        if let x = f.buyerPct { v.buyerPct = x }
        if let x = f.buyerProPct { v.buyerProPct = x }
        if let x = f.creatorPct { v.creatorPct = x }
        if let x = f.creatorProPct { v.creatorProPct = x }
        if let x = f.byocPct { v.byocPct = x }
        if let x = f.autoApproveHours { v.autoApproveHours = x }
        if let x = f.stylePackPct { v.stylePackPct = x }
        if let x = f.editableHandoffThb { v.editableHandoffThb = x }
        if let x = f.editableHandoffCreatorThb { v.editableHandoffCreatorThb = x }
        now = v
    }
}

/// 5 → "5%", 2.5 → "2.5%"
func pct(_ n: Double) -> String { (n == n.rounded() ? String(Int(n)) : String(n)) + "%" }
