import Foundation

typealias JSONObject = [String: JSONValue]

/// One stage of the AI on the server: a queued job while the queue is on, else one long request (MOBILE_API.md 5.5).
/// Callers get the same answer, or the same error, either way.
@MainActor
enum AIStage {
    private struct Queued: Decodable { var id: String }
    private struct Job: Decodable { var status: String; var result: JSONValue?; var error: String?; var errorStatus: Double? }
    /// the queue took the job and nobody ever started it
    private struct NotPickedUp: Error {}

    private static var pausedUntil = Date.distantPast
    private static let pickup: TimeInterval = 45, limit: TimeInterval = 20 * 60, pause: TimeInterval = 5 * 60

    static func run(_ kind: String, _ body: JSONObject, run: String) async throws -> JSONValue {
        await AI.shared.load()
        if let s = AI.shared.status, s.queue == true, .now > pausedUntil, (try? JSONEncoder().encode(body).count) ?? .max < Int(s.queueMaxBytes ?? 600_000) - 1024 {
            var id: String?
            do { let q: Queued = try await API.send("POST", "/v1/ai/jobs", JSONValue.object(["kind": .string(kind), "body": .object(body)]), run: run); id = q.id }
            catch let e as APIError where e.status == 503 || e.status == 413 { if e.status == 503 { await AI.shared.load(force: true) } }
            if let id {
                do { return try await answer(of: id) } catch is NotPickedUp { pausedUntil = .now.addingTimeInterval(pause) }
            }
        }
        return try await API.send("POST", "/v1/ai/\(kind)", JSONValue.object(body), run: run, timeout: 300)
    }

    private static func answer(of id: String) async throws -> JSONValue {
        let started = Date.now
        var delay = 800, misses = 0
        do {
            while true {
                try await Task.sleep(for: .milliseconds(delay))
                delay = min(3000, delay + 400)
                let job: Job
                do { job = try await API.get("/v1/ai/jobs/\(id)"); misses = 0 }
                // the job goes on without us: a lost connection is not its end
                catch let e as APIError where e.status == 0 || e.status >= 500 { misses += 1; if misses < 6 { continue }; throw e }
                let waited = Date.now.timeIntervalSince(started)
                switch job.status {
                case "done": return job.result ?? .null
                case "failed": throw APIError(status: Int(job.errorStatus ?? 502), message: job.error ?? "งาน AI ไม่สำเร็จ ลองใหม่อีกครั้ง")
                case "queued" where waited > pickup: API.quietly("DELETE", "/v1/ai/jobs/\(id)"); throw NotPickedUp()
                default: if waited > limit { throw APIError(status: 504, message: "งาน AI ใช้เวลานานผิดปกติ ลองใหม่อีกครั้ง") }
                }
            }
        } catch {
            // nobody waits for it any more: stop it before it uses more
            if Task.isCancelled { API.quietly("DELETE", "/v1/ai/jobs/\(id)") }
            throw error
        }
    }
}

extension Error {
    /// Ends the whole cut instead of going on with the plain one: stopped, signed out, out of credits, paused, or no connection.
    var stopsCut: Bool {
        if self is CancellationError || (self as? URLError)?.code == .cancelled { return true }
        guard let e = api else { return false }
        return e.needsSignIn || e.outOfCredits || e.aiBlocked || e.offline
    }
}

extension JSONValue {
    /// every number with two decimals: the stages read long lists, and more digits only cost
    var compact: JSONValue {
        switch self {
        case .number(let n): .number((n * 100).rounded() / 100)
        case .list(let l): .list(l.map(\.compact))
        case .object(let o): .object(o.mapValues(\.compact))
        default: self
        }
    }
    static func text(_ s: String?) -> JSONValue? { s.map { .string($0) } }
}
