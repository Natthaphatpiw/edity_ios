import Foundation

/// Sign-in lives on the website's address (`/api/auth/*`). Errors arrive in Thai.
enum AuthClient {
    struct Answer: Decodable { var token: String?; var user: Person? }
    struct Person: Decodable { var id: String?; var name: String?; var email: String?; var emailVerified: Bool?; var image: String? }
    struct Account: Decodable, Identifiable { let id: String; let accountId: String?; let providerId: String }
    struct Device: Decodable, Identifiable { let id: String; let token: String; let createdAt: String?; let updatedAt: String?; let expiresAt: String?; let ipAddress: String?; let userAgent: String? }

    // MARK: signing in

    static func signUp(name: String, email: String, password: String) async throws { let _: Answer = try await call("/sign-up/email", ["name": .string(name), "email": .string(email), "password": .string(password)]) }
    static func signIn(email: String, password: String) async throws { try await enter("/sign-in/email", ["email": .string(email), "password": .string(password)]) }
    static func signIn(email: String, code: String) async throws { try await enter("/sign-in/email-otp", ["email": .string(email), "otp": .string(code)]) }
    static func verify(email: String, code: String) async throws { try await enter("/email-otp/verify-email", ["email": .string(email), "otp": .string(code)]) }
    enum CodeKind: String { case signIn = "sign-in", verify = "email-verification", forgot = "forget-password" }
    static func sendCode(to email: String, for kind: CodeKind) async throws { let _: JSONValue = try await call("/email-otp/send-verification-otp", ["email": .string(email), "type": .string(kind.rawValue)]) }
    static func requestReset(email: String) async throws { let _: JSONValue = try await call("/email-otp/request-password-reset", ["email": .string(email)]) }
    static func resetPassword(email: String, code: String, password: String) async throws { let _: JSONValue = try await call("/email-otp/reset-password", ["email": .string(email), "otp": .string(code), "password": .string(password)]) }
    static func signIn(provider: String, idToken: String, nonce: String? = nil, user: JSONValue? = nil) async throws {
        var token: [String: JSONValue] = ["token": .string(idToken)]
        if let nonce { token["nonce"] = .string(nonce) }
        if let user { token["user"] = user }
        try await enter("/sign-in/social", ["provider": .string(provider), "idToken": .object(token)])
    }

    static func browserGoogleAvailable() async -> Bool {
        struct Providers: Decodable { let google: Bool }
        let providers: Providers? = try? await call("/phone/providers", nil)
        return providers?.google == true
    }

    static func exchange(code: String, verifier: String) async throws {
        try await enter("/phone/exchange", ["code": .string(code), "verifier": .string(verifier)])
    }

    // MARK: while signed in

    /// extends the session; false when it has ended
    static func renew() async throws -> Bool { let v: JSONValue = try await call("/get-session", nil); return v.object != nil }
    static func signOut() async { let _: JSONValue? = try? await call("/sign-out", [:]) }
    static func update(name: String? = nil, image: JSONValue? = nil) async throws {
        var body: [String: JSONValue] = [:]
        if let name { body["name"] = .string(name) }
        if let image { body["image"] = image }
        let _: JSONValue = try await call("/update-user", body)
    }
    static func changePassword(from old: String, to new: String) async throws { try await enter("/change-password", ["currentPassword": .string(old), "newPassword": .string(new), "revokeOtherSessions": true]) }
    static func requestEmailChange(to email: String) async throws { let _: JSONValue = try await call("/email-otp/request-email-change", ["newEmail": .string(email)]) }
    static func changeEmail(to email: String, code: String) async throws { let _: JSONValue = try await call("/email-otp/change-email", ["newEmail": .string(email), "otp": .string(code)]) }
    static func accounts() async throws -> [Account] { try await call("/list-accounts", nil) }
    /// connects another way in to this account; the address has to be the same
    static func link(provider: String, idToken: String, nonce: String? = nil) async throws {
        var token: [String: JSONValue] = ["token": .string(idToken)]
        if let nonce { token["nonce"] = .string(nonce) }
        let _: JSONValue = try await call("/link-social", ["provider": .string(provider), "idToken": .object(token)])
    }
    /// `accountId` is the `id` of the row, not the provider's number
    static func unlink(_ accountId: String) async throws { let _: JSONValue = try await call("/unlink-account", ["accountId": .string(accountId)]) }
    static func devices() async throws -> [Device] { try await call("/list-sessions", nil) }
    static func revoke(_ device: Device) async throws { let _: JSONValue = try await call("/revoke-session", ["token": .string(device.token)]) }
    static func revokeOthers() async throws { let _: JSONValue = try await call("/revoke-other-sessions", [:]) }

    // MARK: -

    /// a call that ends with a session: keep both strings, then read the account
    private static func enter(_ path: String, _ body: [String: JSONValue]) async throws {
        let a: Answer = try await call(path, body, entering: true)
        guard let token = a.token, !token.isEmpty else { throw APIError(status: 500, message: "เข้าสู่ระบบไม่สำเร็จ ลองใหม่อีกครั้ง") }
        Keychain.write(.api, token)
        await Session.shared.signedIn()
    }

    private static func call<T: Decodable>(_ path: String, _ body: [String: JSONValue]?, entering: Bool = false) async throws -> T {
        var r = URLRequest(url: Hosts.auth.appending(path: "/api/auth" + path))
        r.httpMethod = body == nil ? "GET" : "POST"
        let previous = Keychain.read(.auth)
        if !entering, let t = previous { r.setValue("Bearer \(t)", forHTTPHeaderField: "Authorization") }
        if let body { r.httpBody = try JSONEncoder().encode(body); r.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        let (data, http) = try await API.load(r)
        guard (200..<300).contains(http.statusCode) else {
            let e = try? JSONDecoder().decode([String: JSONValue].self, from: data)
            throw APIError(status: http.statusCode, message: e?["message"]?.string ?? "ระบบสมาชิกขัดข้องชั่วคราว ลองใหม่อีกครั้ง", code: e?["code"]?.string)
        }
        let answer = try JSONDecoder().decode(T.self, from: data.isEmpty ? Data("null".utf8) : data)
        if previous != Keychain.read(.auth) { throw CancellationError() }
        if entering, let current = Keychain.read(.api), let incoming = (answer as? Answer)?.token, current != incoming {
            await RemoteAlerts.shared.signOut()
            guard previous == Keychain.read(.auth) else { throw CancellationError() }
            await Session.shared.ended()
        }
        if let t = http.value(forHTTPHeaderField: "set-auth-token"), !t.isEmpty {
            let plain = t.removingPercentEncoding ?? t
            Keychain.write(.auth, plain)
            if let raw = plain.split(separator: ".").first { Keychain.write(.api, String(raw)) }
        }
        return answer
    }
}
