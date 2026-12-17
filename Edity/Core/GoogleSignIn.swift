import AuthenticationServices
import CryptoKit
import UIKit

/// Google sign-in through the system's browser sheet (OAuth with PKCE): no library needed.
/// Prefer the iOS OAuth client when configured. Otherwise use the website in the system browser.
@MainActor
enum GoogleSignIn {
    static func browserLogin() async throws {
        let state = random(), verifier = random()
        let challenge = Data(SHA256.hash(data: Data(verifier.utf8))).urlSafe
        let start = Hosts.auth.appending(path: "/api/auth/phone/google").appending(queryItems: [
            URLQueryItem(name: "state", value: state), URLQueryItem(name: "challenge", value: challenge)
        ])
        let response = try await Browser().open(start, scheme: "edity")
        let query = URLComponents(url: response, resolvingAgainstBaseURL: false)?.queryItems ?? []
        guard response.scheme == "edity", response.host == "oauth", response.path == "/google",
              query.first(where: { $0.name == "state" })?.value == state else { throw CancellationError() }
        guard let code = query.first(where: { $0.name == "code" })?.value, code.count == 43 else { throw CancellationError() }
        try await AuthClient.exchange(code: code, verifier: verifier)
    }

    static func run(clientId: String) async throws {
        let (token, nonce) = try await ask(clientId: clientId)
        try await AuthClient.signIn(provider: "google", idToken: token, nonce: nonce)
    }
    /// connects Google to the account that is signed in
    static func link(clientId: String) async throws {
        let (token, nonce) = try await ask(clientId: clientId)
        try await AuthClient.link(provider: "google", idToken: token, nonce: nonce)
    }

    private static func ask(clientId: String) async throws -> (String, String) {
        let scheme = clientId.split(separator: ".").reversed().joined(separator: ".")
        let back = scheme + ":/oauth2redirect", verifier = random(), nonce = random()
        var c = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        c.queryItems = [.init(name: "client_id", value: clientId), .init(name: "redirect_uri", value: back), .init(name: "response_type", value: "code"), .init(name: "scope", value: "openid email profile"),
                        .init(name: "code_challenge", value: Data(SHA256.hash(data: Data(verifier.utf8))).urlSafe), .init(name: "code_challenge_method", value: "S256"), .init(name: "nonce", value: nonce), .init(name: "prompt", value: "select_account")]
        let url = try await Browser().open(c.url!, scheme: scheme)
        guard let code = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "code" })?.value else { throw APIError(status: 400, message: "เข้าสู่ระบบไม่สำเร็จ ลองใหม่อีกครั้ง") }
        var r = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        r.httpMethod = "POST"
        r.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var f = URLComponents()
        f.queryItems = [.init(name: "client_id", value: clientId), .init(name: "code", value: code), .init(name: "code_verifier", value: verifier), .init(name: "grant_type", value: "authorization_code"), .init(name: "redirect_uri", value: back)]
        r.httpBody = f.percentEncodedQuery.map { Data($0.utf8) }
        let (d, _) = try await API.load(r)
        guard let token = try? JSONDecoder().decode([String: JSONValue].self, from: d)["id_token"]?.string else { throw APIError(status: 400, message: "อ่านข้อมูลจากผู้ให้บริการไม่ได้ ลองใหม่อีกครั้ง") }
        return (token, nonce)
    }

    private static func random() -> String { Data((0..<32).map { _ in UInt8.random(in: 0...255) }).urlSafe }

    private final class Browser: NSObject, ASWebAuthenticationPresentationContextProviding {
        private var session: ASWebAuthenticationSession?
        func open(_ url: URL, scheme: String) async throws -> URL {
            try await withCheckedThrowingContinuation { done in
                let s = ASWebAuthenticationSession(url: url, callback: .customScheme(scheme)) { back, error in
                    if let back { done.resume(returning: back) } else { done.resume(throwing: (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin ? CancellationError() : error ?? CancellationError()) }
                }
                s.presentationContextProvider = self
                session = s
                if !s.start() { session = nil; done.resume(throwing: APIError(status: 400, message: "เปิดเบราว์เซอร์ไม่ได้ ลองอีกครั้ง")) }
            }
        }
        func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor() }
    }
}

private extension Data { var urlSafe: String { base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") } }
