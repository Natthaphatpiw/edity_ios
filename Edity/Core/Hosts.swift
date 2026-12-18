import Foundation
import os

/// The two addresses the app talks to. Debug builds use the servers on this Mac; `/v1/app/config` may move them.
/// A debug build can also be pointed elsewhere: launch with `-EdityAPI https://… -EdityWeb https://…`.
enum Hosts {
    #if DEBUG
    private static let apiDefault = "http://localhost:8787", webDefault = "http://localhost:3000"
    #else
    private static let apiDefault = "https://editybackend.vercel.app", webDefault = "https://www.edityaicreate.com"
    #endif

    #if DEBUG
    static let api = URL(string: UserDefaults.standard.string(forKey: "EdityAPI") ?? apiDefault)!
    private static let initialWeb = URL(string: UserDefaults.standard.string(forKey: "EdityWeb") ?? webDefault)!
    #else
    static let api = URL(string: apiDefault)!
    private static let initialWeb = URL(string: webDefault)!
    #endif
    private static let targets = OSAllocatedUnfairLock(initialState: (initialWeb, initialWeb))
    // Only a first-party HTTPS origin can receive signed credentials. Local builds stay pinned.
    static func trusted(_ origin: String?) -> URL {
        guard initialWeb.absoluteString == "https://www.edityaicreate.com",
              let origin, ["https://www.edityaicreate.com", "https://edityaicreate.com"].contains(origin) else { return initialWeb }
        return URL(string: origin) ?? initialWeb
    }
    static func update(web: String?, auth: String?) {
        targets.withLock { $0 = (trusted(web), trusted(auth ?? web)) }
    }
    static var web: URL { targets.withLock { $0.0 } }
    static var auth: URL { targets.withLock { $0.1 } }
    /// where file bytes go; only a debug build on this Mac has its own store
    #if DEBUG
    static let blob = (UserDefaults.standard.string(forKey: "EdityBlob") ?? (api.host() == "localhost" ? "http://localhost:8798" : nil)).flatMap { URL(string: $0) }
    #else
    static let blob: URL? = nil
    #endif
    /// The address people see and share: the website this build belongs to, so a link made on a test server never leads to the live site.
    static var site: URL { web }

    /// Pictures and sounds of the site itself arrive as `/brand/…`.
    static func media(_ address: String?) -> URL? {
        guard let address, !address.isEmpty else { return nil }
        if address.hasPrefix("/v1/") { return URL(string: address, relativeTo: api)?.absoluteURL }
        if address.hasPrefix("/") { return URL(string: address, relativeTo: web)?.absoluteURL }
        return URL(string: address) ?? address.addingPercentEncoding(withAllowedCharacters: .urlFragmentAllowed).flatMap(URL.init(string:))
    }
}
