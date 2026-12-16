import Foundation

/// The code of a friend's invite link: kept until there is an account, then claimed once.
@MainActor
enum Invite {
    private static let key = "invite"

    static func keep(_ url: URL) {
        let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "ref" }?.value ?? ""
        if code.wholeMatch(of: /(?i)ED[0-9A-F]{6}/) != nil { UserDefaults.standard.set(code.uppercased(), forKey: key) }
    }

    static func claim() async {
        guard let code = UserDefaults.standard.string(forKey: key), Session.shared.signedIn else { return }
        struct Body: Encodable { let code: String }
        struct Done: Decodable {}
        do {
            let _: Done = try await API.send("POST", "/v1/referrals/claim", Body(code: code))
            UserDefaults.standard.removeObject(forKey: key)
            await Session.shared.refresh()
        } catch let e as APIError where (400..<500).contains(e.status) && e.status != 401 && e.status != 429 {
            // refused for good: used, too old, wrong code
            UserDefaults.standard.removeObject(forKey: key)
        } catch {}
    }
}
