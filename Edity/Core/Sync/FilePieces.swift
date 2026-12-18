import Foundation

/// A file of the account on its way to this phone, 8 MB at a time: a line that drops costs one piece, no answer takes the server longer than it may,
/// and what came is on disk, so it goes on from there the next time. Nothing is held in memory.
enum FilePieces {
    static let piece = 8 << 20

    static func fetch(_ f: ProjectFile, into folder: URL, progress: @escaping @MainActor (Double) -> Void) async throws -> URL {
        let all = Int(f.bytes), part = folder.appending(path: "\(f.assetId).part")
        guard all > 0, let from = URL(string: f.url) else { throw APIError(status: 404, message: "ไม่พบไฟล์ \(f.name) ในบัญชี") }
        var at = size(part)
        if at > all { try? FileManager.default.removeItem(at: part); at = 0 }
        if let free = VideoExport.freeSpace(), free < Int64(all - at) + 30_000_000 { throw APIError(status: 507, message: "พื้นที่ในเครื่องไม่พอสำหรับไฟล์ของโปรเจกต์นี้ ลบไฟล์ที่ไม่ใช้แล้วลองใหม่") }
        let mobile = await Net.shared.mobile
        var tries = 0
        while at < all {
            try Task.checkCancellation()
            var r = URLRequest(url: from)
            r.setValue("bytes=\(at)-\(min(all, at + piece) - 1)", forHTTPHeaderField: "Range")
            r.allowsExpensiveNetworkAccess = mobile
            do {
                let (got, answer) = try await API.session.download(for: r)
                defer { try? FileManager.default.removeItem(at: got) }
                switch (answer as? HTTPURLResponse)?.statusCode ?? 0 {
                case 206: try add(got, to: part)
                // a server that sends the whole file anyway
                case 200:
                    try? FileManager.default.removeItem(at: part)
                    try FileManager.default.moveItem(at: got, to: part)
                case let status: throw APIError(status: status, message: "โหลดไฟล์ \(f.name) ไม่สำเร็จ ลองอีกครั้ง")
                }
                let now = size(part)
                guard now > at else { throw URLError(.zeroByteResource) }
                (at, tries) = (now, 0)
                let done = Double(at) / Double(all)
                await progress(min(1, done))
            } catch {
                try Task.checkCancellation()
                // a full disk can stop in the middle of a piece: what is there is right, so it goes on after it
                at = size(part)
                tries += 1
                // a link that ran out does not come back by asking again
                guard tries <= 3, error.api.map({ $0.status >= 500 }) ?? true else { throw error is URLError ? APIError(status: 0, message: "โหลดไฟล์ \(f.name) ไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง") : error }
                try await Task.sleep(for: .seconds(tries))
            }
        }
        guard at == all else { try? FileManager.default.removeItem(at: part); throw APIError(status: 502, message: "โหลดไฟล์ \(f.name) มาไม่ครบ ลองอีกครั้ง") }
        return part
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
