import AVFoundation
import Foundation

/// A clip handed to the AI. It keeps the file for 48 hours, so one that was sent is used again for 46.
struct AIFile: Codable, Sendable {
    var uri: String
    var mimeType: String
    var name: String
    var state: String?
    var sent: Date?

    var json: JSONValue { ["uri": .string(uri), "mimeType": .string(mimeType)] }

    private static let key = "ai-files"
    /// the server takes no larger body; bigger clips go through the store
    private static let direct = 4 << 20

    @MainActor static func of(_ file: MediaFile, run: String) async throws -> AIFile {
        if let f = kept[file.id] { return f }
        let small = await copy(of: file)
        defer { if small != file.url { try? FileManager.default.removeItem(at: small) } }
        let name = small == file.url ? file.name : (file.name as NSString).deletingPathExtension + ".mp4", type = Upload.mime(small).hasPrefix("video/") ? Upload.mime(small) : "video/mp4"
        let bytes = (try? small.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        var f: AIFile
        if bytes <= direct { f = try await post(small, name: name, type: type, run: run) } else {
            let stored = try await Upload.file(small, as: .ai, name: name, type: type)
            guard let got: AIFile = try await AIStage.run("upload", ["blobUrl": .string(stored.url), "name": .string(name), "mimeType": .string(type)], run: run).decoded() else { throw APIError(status: 502, message: "อัปโหลดคลิปไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่") }
            f = got
        }
        let started = Date.now
        while let s = f.state, s != "ACTIVE" {
            guard Date.now.timeIntervalSince(started) < 600 else { throw APIError(status: 504, message: "ใช้เวลาเตรียมคลิปนานเกินไป ลองคลิปที่สั้นลง") }
            try await Task.sleep(for: .seconds(3))
            f = try await API.get("/v1/ai/files/\(f.name.replacingOccurrences(of: "files/", with: ""))")
        }
        f.sent = .now
        kept[file.id] = f
        return f
    }

    @MainActor private static var kept: [String: AIFile] {
        get { (UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode([String: AIFile].self, from: $0) } ?? [:]).filter { Date.now.timeIntervalSince($0.value.sent ?? .distantPast) < 46 * 3600 } }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key) }
    }

    private static func post(_ file: URL, name: String, type: String, run: String) async throws -> AIFile {
        let edge = "edity-" + UUID().uuidString
        var body = Data()
        func add(_ s: String) { body.append(Data(s.utf8)) }
        for (k, v) in [("name", name), ("mimeType", type)] { add("--\(edge)\r\nContent-Disposition: form-data; name=\"\(k)\"\r\n\r\n\(v)\r\n") }
        add("--\(edge)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"clip.\(file.pathExtension)\"\r\nContent-Type: \(type)\r\n\r\n")
        body.append(try Data(contentsOf: file))
        add("\r\n--\(edge)--\r\n")
        var r = URLRequest(url: Hosts.api.appending(path: "/v1/ai/upload"))
        r.httpMethod = "POST"
        r.timeoutInterval = 300
        r.httpBody = body
        r.setValue("multipart/form-data; boundary=\(edge)", forHTTPHeaderField: "Content-Type")
        r.setValue(run, forHTTPHeaderField: "X-Edity-Run")
        if let token = Keychain.read(.api) { r.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (d, http) = try await API.load(r)
        guard (200..<300).contains(http.statusCode) else {
            let e = try? JSONDecoder().decode(JSONValue.self, from: d)
            throw APIError(status: http.statusCode, message: e?["error"]?.string ?? "อัปโหลดคลิปไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่", code: e?["code"]?.string)
        }
        guard let f = try? JSONDecoder().decode(AIFile.self, from: d) else { throw APIError(status: 502, message: "อัปโหลดคลิปไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่") }
        return f
    }

    /// A 720p copy with the same time line: the AI sees as much, and far less has to be sent. The file itself when a copy is no smaller or cannot be made.
    private static func copy(of file: MediaFile) async -> URL {
        guard file.bytes > 12_000_000, let x = AVAssetExportSession(asset: AVURLAsset(url: file.url), presetName: AVAssetExportPreset1280x720) else { return file.url }
        let to = URL.temporaryDirectory.appending(path: "ai-\(file.id).mp4")
        try? FileManager.default.removeItem(at: to)
        x.shouldOptimizeForNetworkUse = true
        do { try await x.export(to: to, as: .mp4) } catch { return file.url }
        let made = AVURLAsset(url: to), bytes = (try? to.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? .max
        // every cut is placed by seconds on the original: a copy that runs differently is of no use
        guard Double(bytes) < file.bytes * 0.8, let d = try? await made.load(.duration).seconds, abs(d - file.duration) < 0.06 else { try? FileManager.default.removeItem(at: to); return file.url }
        return to
    }
}
