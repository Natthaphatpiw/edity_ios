import Foundation

typealias JSONObject = [String: JSONValue]

/// One stage of the AI on the server: a queued job while the queue is on, else one long request (MOBILE_API.md 5.5).
/// Callers get the same answer, or the same error, either way.
@MainActor
enum AIStage {
    private struct Queued: Decodable { var id: String }
    private struct Job: Decodable { var status: String; var createdAt: String?; var result: JSONValue?; var error: String?; var errorStatus: Double? }
    /// the queue took the job and nobody ever started it
    private struct NotPickedUp: Error {}

    private static var pausedUntil = Date.distantPast
    private static let pickup: TimeInterval = 45, limit: TimeInterval = 20 * 60, pause: TimeInterval = 5 * 60

    static func run(_ kind: String, _ body: JSONObject, run: String) async throws -> JSONValue { try await go(kind, body, run: run, step: kind, log: nil) }

    /// One step of a request that can go on after the app was closed. `step` is its name within the request (MOBILE_API.md 5.5).
    static func run(_ kind: String, _ body: JSONObject, in r: AIRun, step: String? = nil) async throws -> JSONValue {
        await AI.shared.load()
        try r.check()
        // an API that cannot resume does not know the names
        guard AI.shared.status?.resume == true else { return try await go(kind, body, run: r.id, step: kind, log: nil) }
        let step = step ?? kind
        if let was = try await earlier(step, in: r, free: kind == "upload") { return was.result }
        return try await go(kind, body, run: r.id, step: step, log: r)
    }

    /// A request that is one long call and one step: a picture, the openings of a clip. Asked again it gives back what is there.
    static func ask(_ path: String, _ body: JSONObject, in r: AIRun, step: String) async throws -> JSONValue {
        await AI.shared.load()
        guard AI.shared.status?.resume == true else {
            if r.begun { throw APIError(status: 0, message: "ติดต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง") }
            return try await API.send("POST", path, JSONValue.object(body), run: r.id, timeout: 300)
        }
        if let was = try await earlier(step, in: r, free: false) { return was.result }
        return try await long(path, body, step: step, log: r)
    }

    /// Nobody wants a request any more: what still runs for it stops, and is not charged.
    static func letGo(_ run: String, again: Bool = true) {
        Task {
            await AI.shared.load()
            guard AI.shared.status?.resume == true, let l: AIJobList = try? await API.get("/v1/ai/jobs", ["run": run]) else { return }
            for j in l.jobs where j.status == "queued" || j.status == "running" { API.quietly("DELETE", "/v1/ai/jobs/\(j.id)") }
            // stopped right after it was sent: the server may not have written it down yet
            guard l.jobs.isEmpty, again else { return }
            try? await Task.sleep(for: .seconds(2))
            letGo(run, again: false)
        }
    }

    /// The answer of a step that was started before the app was closed: waits for it while it is still being worked on. Nil when there
    /// is none to be had and the step has to be done again; one that failed cost nothing. `free`: doing it again costs nothing either.
    static func earlier(_ step: String, in r: AIRun, free: Bool, within: TimeInterval = .infinity) async throws -> (result: JSONValue, at: Date)? {
        guard let id = r.job(step) else { return nil }
        let job: Job
        do { job = try await API.get("/v1/ai/jobs/\(id)") } catch let e as APIError where e.status == 404 || e.status >= 500 {
            if e.status == 404, !free { throw APIError(status: 410, message: "ผลงานนี้เก็บไว้ครบ 7 วันแล้ว", code: "expired") }
            return nil
        }
        do {
            let at = job.createdAt.flatMap(Fmt.date) ?? .now
            if job.status == "failed" || Date.now.timeIntervalSince(at) > within { return nil }
            return (job.status == "done" ? job.result ?? .null : try await answer(of: id, for: r), at)
        } catch is NotPickedUp { pausedUntil = .now.addingTimeInterval(pause); return nil } catch let e as APIError where e.status >= 500 { return nil }
    }

    private static func go(_ kind: String, _ body: JSONObject, run: String, step: String, log: AIRun?) async throws -> JSONValue {
        await AI.shared.load()
        if let s = AI.shared.status, s.queue == true, .now > pausedUntil, (try? JSONEncoder().encode(body).count) ?? .max < Int(s.queueMaxBytes ?? 600_000) - 1024 {
            var id: String?
            do { let q: Queued = try await API.send("POST", "/v1/ai/jobs", JSONValue.object(["kind": .string(kind), "body": .object(body), "step": log.map { _ in .string(step) }, "projectId": log.map { .string($0.kept.projectId) }].compactMapValues { $0 }), run: run); id = q.id }
            catch let e as APIError where e.status == 503 || e.status == 413 { if e.status == 503 { await AI.shared.load(force: true) } }
            if let id {
                log?.started(step, id)
                do { return try await answer(of: id, for: log) } catch is NotPickedUp { pausedUntil = .now.addingTimeInterval(pause) }
            }
        }
        guard let log else { return try await API.send("POST", "/v1/ai/\(kind)", JSONValue.object(body), run: run, timeout: 300) }
        return try await long("/v1/ai/\(kind)", body, step: step, log: log)
    }

    private static func long(_ path: String, _ body: JSONObject, step: String, log: AIRun) async throws -> JSONValue {
        log.started(step)
        while true {
            do { return try await API.send("POST", path, JSONValue.object(body), run: log.id, timeout: 300, headers: ["X-Edity-Step": step, "X-Edity-Project": log.kept.projectId]) }
            // asked for before the app was closed, and still being worked on
            catch let e as APIError where e.code == "running" && e.id != nil && log.job(step) != e.id {
                log.started(step, e.id!)
                if let was = try await earlier(step, in: log, free: true) { return was.result }
            }
        }
    }

    private static func answer(of id: String, for log: AIRun?) async throws -> JSONValue {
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
            if Task.isCancelled, log?.leaving != true { API.quietly("DELETE", "/v1/ai/jobs/\(id)") }
            throw error
        }
    }
}

extension Error {
    /// Ends the whole cut instead of going on with the plain one: stopped, signed out, out of credits, paused, no connection, or what was paid for has expired.
    var stopsCut: Bool {
        if self is CancellationError || (self as? URLError)?.code == .cancelled { return true }
        guard let e = api else { return false }
        return e.needsSignIn || e.outOfCredits || e.aiBlocked || e.offline || e.expired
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
