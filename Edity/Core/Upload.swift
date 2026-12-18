import Foundation

/// Sending files to the store: the API gives a token for one path, the bytes go straight to Vercel Blob (MOBILE_API.md 5.3).
enum Upload {
    enum Kind {
        /// a clip for the AI, gone after a day
        case ai
        case video, image, preview, doc
        /// footage kept with a project, for the account the project belongs to
        case project(String)
        case order(String)

        fileprivate var payload: String { switch self { case .ai: #"{"kind":"ai"}"#; case .video: #"{"kind":"video"}"#; case .image: #"{"kind":"image"}"#; case .preview: #"{"kind":"preview"}"#; case .doc: #"{"kind":"doc"}"#; case .project: #"{"kind":"project"}"#; case .order(let id): #"{"orderId":"\#(id)"}"# } }
        /// The server compares it with who is signed in by now, and takes nothing (409 "account") when that is somebody else.
        fileprivate var whose: [String: String] { if case .project(let owner) = self { ["X-Edity-Account": owner] } else { [:] } }
        @MainActor fileprivate func folder() throws -> String {
            if case .project(let owner) = self { return "projects/\(owner)" }
            guard let me = Session.shared.user?.id else { throw APIError(status: 401, message: "เข้าสู่ระบบก่อนใช้งาน", code: "signin") }
            return switch self { case .ai: "ai"; case .video: "videos/\(me)"; case .image: "images/\(me)"; case .preview: "previews/\(me)"; case .doc: "docs/\(me)"; case .project: ""; case .order(let id): "orders/\(id)" }
        }
    }

    struct Stored: Decodable, Sendable { var url = ""; var pathname = ""; var contentType = "" }
    private struct Status: Decodable { var ready: Bool?; var prefix: String?; var access: String? }
    private struct Token: Decodable { var clientToken: String }
    private struct Started: Decodable { var key: String; var uploadId: String }
    private struct Failure: Decodable { struct Why: Decodable { var code: String? }; var error: Why? }
    private struct Tag: Decodable { var etag: String }
    private struct Part: Codable { var partNumber: Int; var etag: String }

    /// A long upload as far as it came. The store keeps the parts it has, so the next time only the rest is sent.
    private struct Held: Codable { var path, key, uploadId: String; var size: Int; var since: Date; var parts: [Part] }

    /// Sends a file and returns its address. `progress` runs from 0 to 1 on the main actor.
    /// `held`: where an upload in parts is written down, so that it goes on after the app was closed. Such a file goes over mobile data only when the person allows it.
    static func file(_ file: URL, as kind: Kind, name: String? = nil, type: String? = nil, held: URL? = nil, progress: (@MainActor (Double) -> Void)? = nil) async throws -> Stored {
        let status: Status = try await API.get("/v1/uploads/status")
        guard status.ready != false, let prefix = status.prefix else { throw APIError(status: 503, message: "ที่เก็บไฟล์ปิดใช้งานชั่วคราว ลองใหม่ภายหลัง") }
        let size = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size > 0 else { throw APIError(status: 400, message: "อ่านไฟล์นี้ไม่ได้ ลองเลือกใหม่") }
        let parts = size > 50 << 20
        // after a day the store may have let go of the parts
        var old = held.flatMap { try? JSONDecoder().decode(Held.self, from: Data(contentsOf: $0)) }.flatMap { $0.size == size && Date.now.timeIntervalSince($0.since) < 86_400 && parts ? $0 : nil }
        let path = if let old { old.path } else { "\(prefix)/\(try await kind.folder())/\(safe(name ?? file.lastPathComponent))" }
        let token: Token = try await API.send("POST", "/v1/uploads", JSONValue.object(["type": "blob.generate-client-token", "payload": ["pathname": .string(path), "clientPayload": .string(kind.payload), "multipart": .bool(parts)]]), headers: kind.whose)
        let to = Target(path: path, token: token.clientToken, access: status.access ?? "public", type: type ?? mime(file), mobile: held == nil ? true : await Net.shared.mobile)
        let report: @Sendable (Double) -> Void = { p in if let progress { Task { @MainActor in progress(p) } } }
        let done: Stored
        if parts {
            do { done = try await sendParts(file, size: size, to: to, old, held, report) } catch {
                // the store does not know that upload any more: from the start, once
                guard old != nil, let s = error.api?.status, (400..<500).contains(s), s != 429 else { throw error }
                old = nil
                done = try await sendParts(file, size: size, to: to, nil, held, report)
            }
            if let held { try? FileManager.default.removeItem(at: held) }
        } else { done = try await sendWhole(file, to: to, report) }
        report(1)
        return done
    }

    static func data(_ data: Data, as kind: Kind, name: String, type: String, progress: (@MainActor (Double) -> Void)? = nil) async throws -> Stored {
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString + "-" + safe(name))
        try data.write(to: f)
        defer { try? FileManager.default.removeItem(at: f) }
        return try await file(f, as: kind, name: name, type: type, progress: progress)
    }

    static func mime(_ f: URL) -> String {
        switch f.pathExtension.lowercased() { case "mp4", "m4v": "video/mp4"; case "mov", "qt": "video/quicktime"; case "webm": "video/webm"; case "jpg", "jpeg": "image/jpeg"; case "png": "image/png"; case "webp": "image/webp"; case "pdf": "application/pdf"; case "mp3": "audio/mpeg"; case "m4a": "audio/mp4"; case "wav": "audio/wav"; default: "application/octet-stream" }
    }

    // MARK: the store's protocol

    private struct Target: Sendable {
        let path: String, token: String, access: String, type: String
        var mobile = true
        func request(_ method: String, _ tail: String = "", attempt: Int, _ headers: [String: String] = [:]) -> URLRequest {
            let escaped = path.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(.init(charactersIn: "-_."))) ?? path
            var r = URLRequest(url: URL(string: "https://vercel.com/api/blob\(tail.isEmpty ? "/" : tail)?pathname=\(escaped)")!)
            if let local = Hosts.blob { r.url = URL(string: "\(local.absoluteString)\(tail.isEmpty ? "/" : tail)?pathname=\(escaped)") }
            r.httpMethod = method
            r.timeoutInterval = 300
            r.allowsExpensiveNetworkAccess = mobile
            let store = token.split(separator: "_").dropFirst(3).first.map(String.init) ?? ""
            let own = ["authorization": "Bearer \(token)", "x-api-version": "13", "x-vercel-blob-access": access, "x-vercel-blob-store-id": store, "x-content-type": type,
                       "x-api-blob-request-id": "\(store):\(Int(Date.now.timeIntervalSince1970 * 1000)):\(String(UInt32.random(in: 0...UInt32.max), radix: 16))", "x-api-blob-request-attempt": "\(attempt)"]
            for (k, v) in own.merging(headers, uniquingKeysWith: { $1 }) { r.setValue(v, forHTTPHeaderField: k) }
            return r
        }
    }

    private static func sendWhole(_ file: URL, to t: Target, _ report: @escaping @Sendable (Double) -> Void) async throws -> Stored {
        try await patient { try decode(await API.session.upload(for: t.request("PUT", attempt: $0), fromFile: file, delegate: Watch(report))) }
    }

    private static func sendParts(_ file: URL, size: Int, to t: Target, _ old: Held?, _ held: URL?, _ report: @escaping @Sendable (Double) -> Void) async throws -> Stored {
        let start: Started = if let old { Started(key: old.key, uploadId: old.uploadId) } else { try await patient { try decode(await API.session.upload(for: t.request("POST", "/mpu", attempt: $0, ["x-mpu-action": "create"]), from: Data())) } }
        let since = old?.since ?? .now
        let chunk = 8 << 20, count = (size + chunk - 1) / chunk
        let key = start.key.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(.init(charactersIn: "-_."))) ?? start.key
        @Sendable func part(_ n: Int) async throws -> Part {
            let h = try FileHandle(forReadingFrom: file)
            defer { try? h.close() }
            try h.seek(toOffset: UInt64(n * chunk))
            let bytes = try h.read(upToCount: chunk) ?? Data()
            let tag: Tag = try await patient { try decode(await API.session.upload(for: t.request("POST", "/mpu", attempt: $0, ["x-mpu-action": "upload", "x-mpu-key": key, "x-mpu-upload-id": start.uploadId, "x-mpu-part-number": "\(n + 1)"]), from: bytes)) }
            return Part(partNumber: n + 1, etag: tag.etag)
        }
        var done = old?.parts ?? []
        let there = Set(done.map(\.partNumber))
        if !done.isEmpty { report(Double(done.count) / Double(count) * 0.98) }
        try await withThrowingTaskGroup(of: Part.self) { group in
            var left = (0..<count).filter { !there.contains($0 + 1) }[...]
            for n in left.prefix(4) { group.addTask { try await part(n) } }
            left = left.dropFirst(4)
            while let p = try await group.next() {
                done.append(p)
                if let held { try? JSONEncoder().encode(Held(path: t.path, key: start.key, uploadId: start.uploadId, size: size, since: since, parts: done)).write(to: held, options: .atomic) }
                report(Double(done.count) / Double(count) * 0.98)
                if let n = left.popFirst() { group.addTask { try await part(n) } }
            }
        }
        let list = try JSONEncoder().encode(done.sorted { $0.partNumber < $1.partNumber })
        return try await patient { try decode(await API.session.upload(for: t.request("POST", "/mpu", attempt: $0, ["x-mpu-action": "complete", "x-mpu-key": key, "x-mpu-upload-id": start.uploadId, "content-type": "application/json"]), from: list)) }
    }

    private static func decode<T: Decodable>(_ answer: (Data, URLResponse)) throws -> T {
        let status = (answer.1 as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let code = (try? JSONDecoder().decode(Failure.self, from: answer.0))?.error?.code
            throw APIError(status: status, message: code == "file_too_large" ? "ไฟล์ใหญ่เกินที่รับได้" : code == "content_type_not_allowed" ? "ไฟล์ชนิดนี้ใช้ไม่ได้" : "ส่งไฟล์ไม่สำเร็จ ลองใหม่อีกครั้ง", code: code)
        }
        return try JSONDecoder().decode(T.self, from: answer.0)
    }

    /// tries again with a growing pause when the network or the store stumbles
    private static func patient<T>(_ work: (Int) async throws -> T) async throws -> T {
        for attempt in 0... {
            do { return try await work(attempt) } catch {
                try Task.checkCancellation()
                let again = error is URLError || ["unknown_error", "service_unavailable", "internal_server_error", "rate_limited"].contains(error.api?.code ?? "") || (error.api?.status ?? 0) >= 500
                guard again, attempt < 4 else { throw error is URLError ? APIError(status: 0, message: "ส่งไฟล์ไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่") : error }
                try await Task.sleep(for: .seconds(pow(2, Double(attempt))))
            }
        }
        throw CancellationError()
    }

    private static func safe(_ name: String) -> String {
        let dot = name.lastIndex(of: "."), ext = dot.map { String(name[$0...]).lowercased() } ?? ""
        let stem = (dot.map { String(name[..<$0]) } ?? name).map { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") ? $0 : "-" }
        let s = String(stem).split(separator: "-").joined(separator: "-").prefix(50)
        return (s.isEmpty ? "file" : String(s)) + ext
    }

    private final class Watch: NSObject, URLSessionTaskDelegate {
        let report: @Sendable (Double) -> Void
        init(_ report: @escaping @Sendable (Double) -> Void) { self.report = report }
        func urlSession(_ s: URLSession, task: URLSessionTask, didSendBodyData n: Int64, totalBytesSent sent: Int64, totalBytesExpectedToSend all: Int64) { if all > 0 { report(Double(sent) / Double(all) * 0.98) } }
    }
}
