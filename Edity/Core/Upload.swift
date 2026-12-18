import Foundation

/// Sending files. The API says where a file goes and what it may be; the bytes go straight to the store (MOBILE_API.md 5.3).
enum Upload {
    enum Kind {
        /// a clip for the AI, gone after a day
        case ai
        case video, image, preview, doc
        /// footage kept with a project, for the account the project belongs to
        case project(String)
        case order(String)

        fileprivate var body: [String: JSONValue] { switch self { case .ai: ["kind": "ai"]; case .video: ["kind": "video"]; case .image: ["kind": "image"]; case .preview: ["kind": "preview"]; case .doc: ["kind": "doc"]; case .project: ["kind": "project"]; case .order(let id): ["orderId": .string(id)] } }
        /// The server compares it with who is signed in by now, and takes nothing (409 "account") when that is somebody else.
        fileprivate var whose: [String: String] { if case .project(let owner) = self { ["X-Edity-Account": owner] } else { [:] } }
    }

    /// A long upload as it was begun. The store keeps the parts it has, so the next time only the rest is sent.
    private struct Held: Codable { var url, ticket: String; var partSize, size: Int; var since: Date }

    private static let rounds = 3
    private static let lost = APIError(status: 0, message: "ส่งไฟล์ไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่")

    /// Sends a file and returns its address. `progress` runs from 0 to 1 on the main actor.
    /// `held`: where an upload in parts is written down, so that it goes on after the app was closed. Such a file goes over mobile data only when the person allows it.
    static func file(_ file: URL, as kind: Kind, name: String? = nil, type: String? = nil, held: URL? = nil, progress: (@MainActor (Double) -> Void)? = nil) async throws -> String {
        let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size > 0 else { throw APIError(status: 400, message: "อ่านไฟล์นี้ไม่ได้ ลองเลือกใหม่") }
        let mobile = held == nil ? true : await Net.shared.mobile
        let report: @Sendable (Double) -> Void = { p in if let progress { Task { @MainActor in progress(p) } } }
        func ask() async throws -> UploadTarget {
            try await API.send("POST", "/v1/uploads", JSONValue.object(kind.body.merging(["name": .string(name ?? file.lastPathComponent), "contentType": .string(type ?? mime(file)), "size": .number(Double(size))]) { a, _ in a }), headers: kind.whose)
        }
        func finish(_ h: Held) async throws -> [UploadPart] {
            let f: UploadFinish = try await API.send("POST", "/v1/uploads/finish", JSONValue.object(["ticket": .string(h.ticket)]), timeout: 60, headers: kind.whose)
            return f.left
        }
        func send(_ h: Held, _ first: [UploadPart]) async throws -> String {
            var left = first
            for _ in 0..<rounds where !left.isEmpty {
                try await parts(left, of: file, h, mobile: mobile, report)
                left = try await finish(h)
            }
            guard left.isEmpty else { throw lost }
            if let held { try? FileManager.default.removeItem(at: held) }
            report(1)
            return h.url
        }

        // after a day the API does not know the upload any more
        if let held, let old = try? JSONDecoder().decode(Held.self, from: Data(contentsOf: held)), old.size == size, Date.now.timeIntervalSince(old.since) < 86_400 {
            do { return try await send(old, try await finish(old)) } catch {
                // given up there: from the start, once
                guard let s = error.api?.status, (400..<500).contains(s), ![401, 409, 429].contains(s) else { throw error }
            }
        }
        for _ in 0..<rounds {
            let to = try await ask()
            if let p = to.parts {
                let h = Held(url: to.url, ticket: p.ticket, partSize: Int(p.partSize), size: size, since: .now)
                if let held { try? JSONEncoder().encode(h).write(to: held, options: .atomic) }
                return try await send(h, p.left)
            }
            guard let p = to.put else { throw APIError(status: 200, message: "อ่านคำตอบจากเซิร์ฟเวอร์ไม่ได้ ลองอัปเดตแอปแล้วเปิดใหม่") }
            // a link that is older than an hour is asked for again
            if try await put(p.url, p.headers, mobile: mobile, { try await API.session.upload(for: $0, fromFile: file, delegate: Watch(report)) }) { report(1); return to.url }
        }
        throw lost
    }

    static func data(_ data: Data, as kind: Kind, name: String, type: String, progress: (@MainActor (Double) -> Void)? = nil) async throws -> String {
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try data.write(to: f)
        defer { try? FileManager.default.removeItem(at: f) }
        return try await file(f, as: kind, name: name, type: type, progress: progress)
    }

    static func mime(_ f: URL) -> String {
        switch f.pathExtension.lowercased() { case "mp4", "m4v": "video/mp4"; case "mov", "qt": "video/quicktime"; case "webm": "video/webm"; case "jpg", "jpeg": "image/jpeg"; case "png": "image/png"; case "webp": "image/webp"; case "pdf": "application/pdf"; case "mp3": "audio/mpeg"; case "m4a": "audio/mp4"; case "wav": "audio/wav"; default: "application/octet-stream" }
    }

    // MARK: to the store

    /// sends these parts, four at a time. One whose link is too old stays behind for the next round
    private static func parts(_ list: [UploadPart], of file: URL, _ h: Held, mobile: Bool, _ report: @escaping @Sendable (Double) -> Void) async throws {
        let count = (h.size + h.partSize - 1) / h.partSize
        var there = count - list.count
        @Sendable func one(_ p: UploadPart) async throws -> Bool {
            let f = try FileHandle(forReadingFrom: file)
            defer { try? f.close() }
            try f.seek(toOffset: UInt64((Int(p.n) - 1) * h.partSize))
            let bytes = try f.read(upToCount: h.partSize) ?? Data()
            return try await put(p.url, [:], mobile: mobile) { try await API.session.upload(for: $0, from: bytes) }
        }
        report(Double(there) / Double(count) * 0.98)
        try await withThrowingTaskGroup(of: Bool.self) { group in
            var left = list[...]
            for _ in 0..<4 { if let p = left.popFirst() { group.addTask { try await one(p) } } }
            while let sent = try await group.next() {
                if sent { there += 1; report(Double(there) / Double(count) * 0.98) }
                if let p = left.popFirst() { group.addTask { try await one(p) } }
            }
        }
    }

    /// One PUT, again with a growing pause when the network or the store stumbles. False: the link is too old.
    private static func put(_ to: String, _ headers: [String: String], mobile: Bool, _ send: (URLRequest) async throws -> (Data, URLResponse)) async throws -> Bool {
        guard let url = URL(string: to) else { throw lost }
        var r = URLRequest(url: url)
        r.httpMethod = "PUT"
        r.timeoutInterval = 300
        r.allowsExpensiveNetworkAccess = mobile
        for (k, v) in headers { r.setValue(v, forHTTPHeaderField: k) }
        for attempt in 0..<5 {
            var status = 0
            do { status = (try await send(r).1 as? HTTPURLResponse)?.statusCode ?? 0 } catch let e as URLError where e.code != .cancelled {}
            try Task.checkCancellation()
            // 412: it is there already, an earlier try arrived and only its answer was lost
            if (200..<300).contains(status) || status == 412 { return true }
            if status == 403 { return false }
            guard status == 0 || status >= 500 || status == 408 || status == 429, attempt < 4 else { break }
            try await Task.sleep(for: .seconds(pow(2, Double(attempt))))
        }
        throw lost
    }

    private final class Watch: NSObject, URLSessionTaskDelegate {
        let report: @Sendable (Double) -> Void
        init(_ report: @escaping @Sendable (Double) -> Void) { self.report = report }
        func urlSession(_ s: URLSession, task: URLSessionTask, didSendBodyData n: Int64, totalBytesSent sent: Int64, totalBytesExpectedToSend all: Int64) { if all > 0 { report(Double(sent) / Double(all) * 0.98) } }
    }
}
