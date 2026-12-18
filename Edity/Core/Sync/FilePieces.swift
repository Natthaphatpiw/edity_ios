import Foundation

/// A file on its way to this phone, 8 MB at a time: a line that drops costs one piece, no answer takes the server longer than it may,
/// and what came is on disk, so it goes on from there. Nothing is held in memory.
enum FilePieces {
    static let piece = 8 << 20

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
        var at = size(part), all = bytes, type: String?, tries = 0
        while all.map({ at < $0 }) ?? true {
            try Task.checkCancellation()
            var r = URLRequest(url: from)
            r.setValue("bytes=\(at)-\(min(all ?? .max, at + piece) - 1)", forHTTPHeaderField: "Range")
            r.allowsExpensiveNetworkAccess = mobile
            do {
                let (got, answer) = try await API.session.download(for: r, delegate: progress.map { Arriving(from: at, bytes: bytes, $0) })
                defer { try? FileManager.default.removeItem(at: got) }
                let http = answer as? HTTPURLResponse
                switch http?.statusCode ?? 0 {
                case 206:
                    all = all ?? whole(answer)
                    guard all != nil else { throw URLError(.badServerResponse) }
                    try add(got, to: part)
                // a server that sends the whole file anyway
                case 200:
                    try? FileManager.default.removeItem(at: part)
                    try FileManager.default.moveItem(at: got, to: part)
                    if bytes == nil { all = size(part) }
                case let status: throw APIError(status: status, message: what + "ไม่สำเร็จ ลองอีกครั้ง")
                }
                type = answer.mimeType ?? type
                let now = size(part)
                guard now > at else { throw URLError(.zeroByteResource) }
                (at, tries) = (now, 0)
                let done = Double(at) / Double(max(1, all ?? at))
                await progress?(min(1, done))
            } catch {
                try Task.checkCancellation()
                // a full disk can stop in the middle of a piece: what is there is right, so it goes on after it
                at = size(part)
                tries += 1
                // a link that ran out does not come back by asking again
                guard tries <= again, error.api.map({ $0.status >= 500 }) ?? true else { throw error is URLError ? APIError(status: 0, message: what + "ไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง") : error }
                try await Task.sleep(for: .seconds(tries))
            }
        }
        guard at == all else { try? FileManager.default.removeItem(at: part); throw APIError(status: 502, message: what + "มาไม่ครบ ลองอีกครั้ง") }
        return type
    }

    /// how long the file is of which this answer is a piece
    private static func whole(_ r: URLResponse?) -> Int? { (r as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Range")?.split(separator: "/").last.flatMap { Int($0) } }

    /// tells how much is here while a piece is on its way
    private final class Arriving: NSObject, URLSessionDownloadDelegate {
        let from: Int, bytes: Int?, report: @MainActor (Double) -> Void
        init(from: Int, bytes: Int?, _ report: @escaping @MainActor (Double) -> Void) { (self.from, self.bytes, self.report) = (from, bytes, report) }
        func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
        func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData n: Int64, totalBytesWritten got: Int64, totalBytesExpectedToWrite all: Int64) {
            let status = (t.response as? HTTPURLResponse)?.statusCode
            guard status == 206 || status == 200, let whole = status == 200 ? Int(all) : bytes ?? FilePieces.whole(t.response), whole > 0 else { return }
            let p = min(1, Double((status == 200 ? 0 : from) + Int(got)) / Double(whole)), report = report
            Task { @MainActor in report(p) }
        }
    }

    private static func size(_ f: URL) -> Int { ((try? FileManager.default.attributesOfItem(atPath: f.path))?[.size] as? Int) ?? 0 }

    private static func add(_ piece: URL, to whole: URL) throws {
        if !FileManager.default.fileExists(atPath: whole.path) { return try FileManager.default.moveItem(at: piece, to: whole) }
        let from = try FileHandle(forReadingFrom: piece), to = try FileHandle(forWritingTo: whole)
        defer { try? from.close(); try? to.close() }
        try to.seekToEnd()
        while let d = try from.read(upToCount: 1 << 20), !d.isEmpty { try to.write(contentsOf: d) }
    }
}
