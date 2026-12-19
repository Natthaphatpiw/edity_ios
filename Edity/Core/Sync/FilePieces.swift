import Foundation

/// A file on its way to this phone, 8 MB at a time: a line that drops costs one piece, no answer takes the server longer than it may,
/// and what came is on disk, so it goes on from there. Nothing is held in memory.
enum FilePieces {
    static let piece = 8 << 20
    /// a connection that brings nothing for this long is left, and the piece is asked for on a new one: a stuck one took 7 to 22 seconds to come back where a new one mostly took 1 to 3.
    /// Each try waits longer, for a server that is only slow to begin
    static let quiet = 6.0
    /// So is one that brings less than this many bytes a second over such a time. About one line in five between Bangkok and Singapore stays at 150 KB a second for as long as it lives:
    /// 20 MB took 130 seconds on it and 23 on the next. Where every line is slow the wait doubles each time, up to a minute, so a slow network is not kept busy with new lines
    static let slow = 256.0 * 1024

    /// a file of the account. What came is kept between tries, so the next time goes on from there too
    static func fetch(_ f: ProjectFile, into folder: URL, progress: @escaping @MainActor (Double) -> Void) async throws -> URL {
        let all = Int(f.bytes), part = folder.appending(path: "\(f.assetId).part")
        guard all > 0, let from = URL(string: f.url) else { throw APIError(status: 404, message: "ไม่พบไฟล์ \(f.name) ในบัญชี") }
        if size(part) > all { try? FileManager.default.removeItem(at: part) }
        if let free = VideoExport.freeSpace(), free < Int64(all - size(part)) + 30_000_000 { throw APIError(status: 507, message: "พื้นที่ในเครื่องไม่พอสำหรับไฟล์ของโปรเจกต์นี้ ลบไฟล์ที่ไม่ใช้แล้วลองใหม่") }
        try await read(from, to: part, bytes: all, name: f.name, mobile: Net.shared.mobile, progress: progress)
        return part
    }

    /// a file somebody is waiting for, as a temporary file. Answers with its type too. `again`: how many more tries in a row a lost line gets
    static func fetch(_ from: URL, name: String = "", again: Int = 3, progress: (@MainActor (Double) -> Void)? = nil) async throws -> (file: URL, type: String?) {
        let part = URL.temporaryDirectory.appending(path: UUID().uuidString + ".part")
        do { return (part, try await read(from, to: part, bytes: nil, name: name, mobile: true, again: again, progress: progress)) }
        catch { try? FileManager.default.removeItem(at: part); throw error }
    }

    /// `bytes`: how long the file is, when that is known; otherwise the first answer says it
    @discardableResult
    private static func read(_ from: URL, to part: URL, bytes: Int?, name: String, mobile: Bool, again: Int = 3, progress: (@MainActor (Double) -> Void)?) async throws -> String? {
        let what = name.isEmpty ? "โหลดไฟล์" : "โหลดไฟล์ \(name) "
        var at = size(part), all = bytes, type: String?, tries = 0, patience = quiet
        // the shared session keeps its lines, so a bad one is left by leaving the session; the next pieces stay on the new one
        var line = API.session
        func close() { if line !== API.session { line.finishTasksAndInvalidate() } }
        defer { close() }
        while all.map({ at < $0 }) ?? true {
            try Task.checkCancellation()
            var r = URLRequest(url: from)
            r.setValue("bytes=\(at)-\(min(all ?? .max, at + piece) - 1)", forHTTPHeaderField: "Range")
            r.allowsExpensiveNetworkAccess = mobile
            r.timeoutInterval = quiet * Double(tries + 1)
            let coming = Arriving(to: part, at: at, bytes: all, patience: patience, progress)
            do {
                try await coming.run(r, on: line)
                patience = coming.patience
                (all, type) = (coming.all, coming.type ?? type)
                let now = size(part)
                guard now > at || now == all else { throw URLError(.zeroByteResource) }
                (at, tries) = (now, 0)
                await progress?(min(1, Double(at) / Double(max(1, all ?? at))))
            } catch {
                try Task.checkCancellation()
                all = all ?? coming.all
                // what came before it stopped is right and stays, so that was not a failure yet
                let now = size(part)
                if now > at { tries = 0 }
                at = now
                close()
                line = URLSession(configuration: API.session.configuration)
                patience = coming.patience
                if coming.slow { continue }
                tries += 1
                let status: Int? = if case .refused(let s) = error as? Refused { s } else { nil }
                // a link that ran out does not come back by asking again
                guard tries <= again, (status ?? 500) >= 500 else {
                    if let status { throw APIError(status: status, message: what + "ไม่สำเร็จ ลองอีกครั้ง") }
                    throw error is URLError ? APIError(status: 0, message: what + "ไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง") : error
                }
                try await Task.sleep(for: .seconds(tries))
            }
        }
        guard at == all else { try? FileManager.default.removeItem(at: part); throw APIError(status: 502, message: what + "มาไม่ครบ ลองอีกครั้ง") }
        return type
    }

    private enum Refused: Error { case refused(Int) }

    /// One answer, written to the end of the file as it arrives: a line that drops costs only what had not come yet.
    /// The session calls it on one queue, and `run` reads it when the answer is over.
    private final class Arriving: NSObject, URLSessionDataDelegate, @unchecked Sendable {
        private let part: URL, report: (@MainActor (Double) -> Void)?
        private var at: Int, out: FileHandle?, problem: Error?, over: CheckedContinuation<Void, Error>?
        private var since = Date.now, then = 0, ranged = false
        private(set) var all: Int?, type: String?, patience: Double, slow = false
        init(to part: URL, at: Int, bytes: Int?, patience: Double, _ report: (@MainActor (Double) -> Void)?) { (self.part, self.at, all, self.patience, self.report) = (part, at, bytes, patience, report) }

        func run(_ r: URLRequest, on line: URLSession) async throws {
            let task = line.dataTask(with: r)
            task.delegate = self
            try await withTaskCancellationHandler { try await withCheckedThrowingContinuation { over = $0; task.resume() } } onCancel: { task.cancel() }
        }

        func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive answer: URLResponse) async -> URLSession.ResponseDisposition {
            do {
                let http = answer as? HTTPURLResponse
                switch http?.statusCode ?? 0 {
                case 206: ranged = true; all = all ?? http?.value(forHTTPHeaderField: "Content-Range")?.split(separator: "/").last.flatMap { Int($0) }
                // a server that sends the whole file anyway
                case 200: at = 0; if answer.expectedContentLength > 0 { all = Int(answer.expectedContentLength) }
                case let status: throw Refused.refused(status)
                }
                guard all != nil else { throw URLError(.badServerResponse) }
                if !FileManager.default.fileExists(atPath: part.path) { try Data().write(to: part) }
                out = try FileHandle(forWritingTo: part)
                try out?.truncate(atOffset: UInt64(at))
                try out?.seekToEnd()
                type = answer.mimeType
                (since, then) = (.now, at)
                return .allow
            } catch { problem = error; return .cancel }
        }

        func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive d: Data) {
            guard problem == nil else { return }
            do { try out?.write(contentsOf: d) } catch { problem = error; dataTask.cancel(); return }
            at += d.count
            let took = Date.now.timeIntervalSince(since)
            if took >= patience {
                // a server that sends the whole file anyway would begin again
                slow = ranged && Double(at - then) < FilePieces.slow * took
                patience = slow ? min(60, patience * 2) : FilePieces.quiet
                if slow { problem = URLError(.timedOut); dataTask.cancel(); return }
                (since, then) = (.now, at)
            }
            guard let report, let all, all > 0 else { return }
            let p = min(1, Double(at) / Double(all))
            Task { @MainActor in report(p) }
        }

        func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            try? out?.close()
            if let e = problem ?? error { over?.resume(throwing: e) } else { over?.resume() }
            over = nil
        }
    }

    private static func size(_ f: URL) -> Int { ((try? FileManager.default.attributesOfItem(atPath: f.path))?[.size] as? Int) ?? 0 }
}
