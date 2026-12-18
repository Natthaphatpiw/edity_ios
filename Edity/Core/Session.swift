import Foundation
import Observation
import UserNotifications

/// Who is signed in. One object for the whole app; read it from any view.
@MainActor @Observable
final class Session {
    static let shared = Session()

    private(set) var user: User? {
        didSet {
            guard oldValue?.id != user?.id else { return }
            if oldValue != nil {
                Cut.shared.putAside()
                ToolShelf.putAside()
                CutDesk.shared.forgetAccount()
                Router.shared.cover = nil
                Router.shared.dropAfterSignIn()
                Router.shared.leave()
            }
            Projects.select(user?.id)
            Projects.shared.sync.soon(1)
            // a clip that was being cut when the app was closed
            Cut.shared.goOn()
        }
    }
    private(set) var creator: CreatorProfile?
    /// false until the first answer (or the copy kept from last time) is there
    private(set) var ready = false
    /// set once after the very first sign-in: credits given as a welcome
    var welcomeCredits: Int?

    var signedIn: Bool { user != nil }
    var isPro: Bool { user?.plan == .pro }
    /// trial accounts use the AI without credits
    var freeAI: Bool { user?.status == "trial" }
    var firstName: String { user?.name.split(separator: " ").first.map(String.init) ?? "" }

    private struct Me: Codable { var user: User; var creator: CreatorProfile?; var welcomeCredits: Double? }
    private static let copy = URL.applicationSupportDirectory.appending(path: "me.json")

    func start() async {
        if Keychain.read(.api) != nil, let d = try? Data(contentsOf: Self.copy), let me = try? JSONDecoder().decode(Me.self, from: d) { user = me.user; creator = me.creator }
        if Keychain.read(.api) == nil { ready = true; return }
        await refresh()
        ready = true
        await Invite.claim()
        // a session lives 30 days from the last time the sign-in host saw it
        let last = UserDefaults.standard.double(forKey: "renewed")
        if let auth = Keychain.read(.auth), Date.now.timeIntervalSince1970 - last > 86_400, let alive = try? await AuthClient.renew(), auth == Keychain.read(.auth) {
            if alive { UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: "renewed") } else { ended() }
        }
    }

    /// reads the account again: after a purchase, an AI run, a change of profile
    func refresh() async {
        guard let current = Keychain.read(.api), let me: Me = try? await API.get("/v1/auth/me"), current == Keychain.read(.api) else { return }
        user = me.user
        creator = me.creator
        if let w = me.welcomeCredits, w > 0 { welcomeCredits = Int(w) }
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(me).write(to: Self.copy, options: .completeFileProtection)
    }

    func signedIn() async {
        await refresh()
        UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: "renewed")
        await Invite.claim()
        await RemoteAlerts.shared.resume()
        await Waiting.shared.load(force: true)
    }

    func signOut() async {
        await RemoteAlerts.shared.signOut()
        await AuthClient.signOut()
        ended()
    }

    /// the server no longer knows this session
    func ended() {
        RemoteAlerts.shared.clear()
        Keychain.write(.api, nil)
        Keychain.write(.auth, nil)
        try? FileManager.default.removeItem(at: Self.copy)
        user = nil
        creator = nil
        welcomeCredits = nil
        Waiting.shared.clear()
        // reminders name this person's work
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
