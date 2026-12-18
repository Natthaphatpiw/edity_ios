import Foundation
import Observation

/// How many things wait for this person, behind the bell and on the chat tab.
/// Read when a screen opens, at most once a minute, like the website does.
@MainActor @Observable
final class Waiting {
    static let shared = Waiting()

    private(set) var hub = 0
    private(set) var employerOrders = 0
    private(set) var employerOffers = 0
    private(set) var invites = 0
    private(set) var inquiries = 0
    /// what the Edity team told them and they have not read
    private(set) var notices = 0
    /// the numbers were read at least once: what comes after that is news
    private(set) var known = false
    private var at = Date.distantPast

    var orders: Int { hub + employerOrders }
    var total: Int { hub + employerOrders + employerOffers + invites + inquiries + notices }

    func clear() { hub = 0; employerOrders = 0; employerOffers = 0; invites = 0; inquiries = 0; notices = 0; known = false; at = .distantPast }

    func take(_ w: WaitingCounts) { hub = Int(w.hub); employerOrders = Int(w.employerOrders); employerOffers = Int(w.employerOffers); invites = Int(w.invites); inquiries = Int(w.inquiries); notices = Int(w.notices); known = true }
    /// some were read just now
    func noticesLeft(_ n: Int) { notices = n }

    func load(force: Bool = false) async {
        guard let token = Keychain.read(.api), Session.shared.signedIn, force || Date.now.timeIntervalSince(at) > 60 else { return }
        at = .now
        if let w: WaitingCounts = try? await API.get("/v1/me/waiting") {
            guard token == Keychain.read(.api) else { return }
            take(w)
            return
        }
        // a server from before that call: the two overviews hold the same counts
        async let h: HubOverview? = try? API.get("/v1/hub/overview")
        async let e: EmployerOverview? = try? API.get("/v1/employer/overview")
        // a side that could not be read keeps its last number
        let (creator, employer) = await (h, e)
        guard token == Keychain.read(.api) else { return }
        if let h = creator { hub = Int(h.ordersToDo); invites = Int(h.invitesNew); inquiries = Int(h.inquiriesNew) }
        if creator != nil || employer != nil { known = true }
        if let e = employer { employerOrders = Int(e.ordersToDo); employerOffers = Int(e.proposalsNew) }
    }
}
