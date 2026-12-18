import Foundation

/// What went wrong, in Thai that can be shown as it is.
struct APIError: LocalizedError, Equatable {
    let status: Int
    let message: String
    /// the server's reason: "credits", "plan", "verify", "payments_closed"…
    var code: String?
    /// what the answer is about, when the server names it: the job that does this already
    var id: String?
    /// the project as another device saved it, when that came first (409 "conflict")
    var newer: CloudProject?

    var errorDescription: String? { message }

    var needsSignIn: Bool { status == 401 || code == "signin" }
    var outOfCredits: Bool { code == "credits" || (status == 402 && code == nil) }
    var needsPlan: Bool { code == "plan" }
    var aiBlocked: Bool { code == "suspended" }
    var offline: Bool { status == 0 }
    /// the server no longer has an answer that was paid for. Doing the step again costs credits again, so the person decides
    var expired: Bool { code == "expired" }
}

extension Error {
    /// the sentence to show for any failure; nil when the work was simply cancelled
    var thai: String? {
        if self is CancellationError || self is Unready || (self as? URLError)?.code == .cancelled { return nil }
        // a server without its AI keys names the key that is missing: nothing the person can do about
        if let m = api?.message, m.contains("_API_KEY") { return "AI ปิดใช้งานชั่วคราว ลองใหม่ภายหลัง" }
        return (self as? APIError)?.message ?? "ทำรายการไม่สำเร็จ ลองใหม่อีกครั้ง"
    }
    var api: APIError? { self as? APIError }
}

/// Every call to edity_backend. No cookies and no Origin header: the token in the header is the whole sign-in.
enum API {
    static let session: URLSession = {
        let c = URLSessionConfiguration.default
        c.httpShouldSetCookies = false
        c.httpCookieStorage = nil
        c.httpCookieAcceptPolicy = .never
        c.timeoutIntervalForRequest = 30
        c.timeoutIntervalForResource = 600
        c.httpAdditionalHeaders = ["User-Agent": userAgent, "Accept-Language": "th"]
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: c)
    }()

    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
    static let userAgent = "Edity/\(version) (iOS)"

    static func get<T: Decodable>(_ path: String, _ query: [String: String?] = [:], headers: [String: String] = [:]) async throws -> T {
        try await call("GET", path, query: query, headers: headers)
    }

    @discardableResult
    static func send<T: Decodable>(_ method: String, _ path: String, _ body: (any Encodable)? = nil, run: String? = nil, timeout: TimeInterval? = nil, headers: [String: String] = [:]) async throws -> T {
        try await call(method, path, body: body, run: run, timeout: timeout, headers: headers)
    }

    /// for calls whose answer does not matter
    static func tell(_ method: String, _ path: String, _ body: (any Encodable)? = nil, headers: [String: String] = [:]) async throws {
        let _: JSONValue = try await call(method, path, body: body, headers: headers)
    }

    /// the answer as it came, for a project: what this app cannot read in it must not get lost
    static func bytes(_ path: String, headers: [String: String] = [:]) async throws -> Data { try await answer("GET", path, headers: headers) }

    /// logging and the like: never blocks, never shows an error
    static func quietly(_ method: String, _ path: String, _ body: (any Encodable & Sendable)? = nil) {
        Task.detached { try? await tell(method, path, body) }
    }

    /// a body that is JSON already
    struct Ready: Encodable { let json: Data }

    private static func call<T: Decodable>(_ method: String, _ path: String, query: [String: String?] = [:], body: (any Encodable)? = nil, run: String? = nil, timeout: TimeInterval? = nil, headers: [String: String] = [:]) async throws -> T {
        let data = try await answer(method, path, query: query, body: body, run: run, timeout: timeout, headers: headers)
        if T.self == JSONValue.self, data.isEmpty { return JSONValue.null as! T }
        do { return try JSONDecoder().decode(T.self, from: data) }
        catch { throw APIError(status: 200, message: "อ่านคำตอบจากเซิร์ฟเวอร์ไม่ได้ ลองอัปเดตแอปแล้วเปิดใหม่") }
    }

    private static func answer(_ method: String, _ path: String, query: [String: String?] = [:], body: (any Encodable)? = nil, run: String? = nil, timeout: TimeInterval? = nil, headers: [String: String] = [:]) async throws -> Data {
        var parts = URLComponents(url: Hosts.api, resolvingAgainstBaseURL: false)!
        let split = path.split(separator: "?", maxSplits: 1)
        parts.path = String(split[0])
        var items = split.count > 1 ? URLComponents(string: "?" + split[1])?.queryItems ?? [] : []
        items += query.compactMap { k, v in v.flatMap { $0.isEmpty ? nil : URLQueryItem(name: k, value: $0) } }.sorted { $0.name < $1.name }
        if !items.isEmpty { parts.queryItems = items }
        var r = URLRequest(url: parts.url!)
        r.httpMethod = method
        if let timeout { r.timeoutInterval = timeout }
        let token = Keychain.read(.api)
        r.setValue("ios", forHTTPHeaderField: "X-Edity-Platform")
        if let token { r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            r.httpBody = try (body as? Ready)?.json ?? JSONEncoder().encode(body)
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let run, path.hasPrefix("/v1/ai") { r.setValue(run, forHTTPHeaderField: "X-Edity-Run") }
        for (k, v) in headers { r.setValue(v, forHTTPHeaderField: k) }

        let (data, http) = try await load(r)
        if http.statusCode == 401, let token, token == Keychain.read(.api) { await Session.shared.ended() }
        guard (200..<300).contains(http.statusCode) else {
            let e = try? JSONDecoder().decode(Failure.self, from: data)
            throw APIError(status: http.statusCode, message: e?.error ?? (http.statusCode == 413 ? "ไฟล์ใหญ่เกินที่เซิร์ฟเวอร์รับได้" : "เกิดข้อผิดพลาด (HTTP \(http.statusCode))"), code: e?.code, id: e?.id, newer: e?.project)
        }
        return data
    }

    private struct Failure: Decodable { let error: String?; let code: String?; let id: String?; let project: CloudProject? }

    #if DEBUG
    /// the tests answer in the server's place; nil lets the call through
    @MainActor static var stand: ((URLRequest) -> (status: Int, json: String)?)?
    #endif

    static func load(_ r: URLRequest) async throws -> (Data, HTTPURLResponse) {
        #if DEBUG
        if let a = await MainActor.run(body: { stand?(r) }) { return (Data(a.json.utf8), HTTPURLResponse(url: r.url!, statusCode: a.status, httpVersion: nil, headerFields: nil)!) }
        #endif
        do {
            let (d, res) = try await session.data(for: r)
            return (d, res as! HTTPURLResponse)
        } catch let e as URLError where e.code != .cancelled {
            throw APIError(status: 0, message: e.code == .timedOut ? "เซิร์ฟเวอร์ใช้เวลานานเกินไป ลองใหม่อีกครั้ง" : "ติดต่อเซิร์ฟเวอร์ไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองใหม่")
        }
    }
}
