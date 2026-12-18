import Foundation
import SwiftUI

/// Handing an Edity project over with an order. The footage lives only on the creator's phone, so every file the project uses goes up to the order's folder first
/// and the project then points at those files. On the brand's side they come down again before the editor opens.
enum ProjectHandoff {
    /// uploads what the project uses and returns the project as the order stores it
    @MainActor static func pack(_ p: Project, order id: String, progress: @escaping @MainActor (Double) -> Void) async throws -> JSONValue {
        let status: UploadStatus = try await API.get("/v1/uploads/status")
        guard status.ready else { throw APIError(status: 503, message: "ที่เก็บไฟล์ยังไม่พร้อม ลองใหม่ในอีกสักครู่") }
        var bare = p
        bare.assets = []
        // files left in the media bin but on no layer stay with the creator
        let uses = (try? JSONEncoder().encode(bare)).flatMap { String(data: $0, encoding: .utf8) } ?? ""
        let used = p.assets.filter { uses.contains($0.id) }
        var files: [String: (url: URL, size: Double)] = [:]
        for a in used where a.source == "upload" {
            let f = try await local(a), size = Double((try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
            guard size <= status.maxBytes || status.maxBytes <= 0 else { throw APIError(status: 413, message: "ไฟล์ \(a.name) ใหญ่เกิน \(Fmt.bytes(status.maxBytes)) ตัดให้สั้นลงแล้วลองใหม่") }
            files[a.id] = (f, size)
        }
        let total = max(1, files.values.reduce(0) { $0 + $1.size })
        var sent = 0.0, out: [MediaAsset] = []
        for var a in used {
            // left out of the stored project: the preview picture and the AI's own copy of the file
            a.thumbnail = nil; a.gemini = nil
            if let f = files[a.id] {
                let before = sent
                a.url = try await Upload.file(f.url, as: .order(id), name: name(a, f.url)) { progress((before + f.size * $0) / total) }.url
                sent += f.size
            }
            out.append(a)
            try Task.checkCancellation()
        }
        bare.assets = out
        progress(1)
        guard let json = JSONValue(encoding: bare) else { throw APIError(status: 400, message: "อ่านโปรเจกต์นี้ไม่ได้ ลองเลือกใหม่") }
        return json
    }

    /// brings a handed-over project's files to this phone and keeps the project next to the others; answers its id
    @MainActor static func take(_ raw: [String: JSONValue], progress: @escaping @MainActor (Double) -> Void) async throws -> String {
        guard var p = JSONValue.object(raw).decoded(Project.self)?.own, !p.clips.isEmpty, plain(p.id) else { throw APIError(status: 400, message: "เปิดโปรเจกต์นี้ไม่ได้ ลองอัปเดตแอปแล้วเปิดใหม่") }
        let shelf = Projects.shared
        let mine = p.assets.indices.filter { p.assets[$0].source == "upload" }
        for (n, i) in mine.enumerated() {
            _ = try await local(p.assets[i])
            p.assets[i].url = ""
            progress(Double(n + 1) / Double(mine.count))
        }
        guard shelf === Projects.shared else { throw CancellationError() }
        p = try await shelf.sync.snapshot(p)
        if shelf.card(p.id) == nil { shelf.save(p) }
        shelf.sync.look()
        return p.id
    }

    /// the file of an asset on this phone, fetched when it is not here yet
    private static func local(_ a: MediaAsset) async throws -> URL {
        // the id becomes a file name
        guard plain(a.id) else { throw APIError(status: 400, message: "ไฟล์ \(a.name) ในโปรเจกต์นี้เปิดไม่ได้") }
        if let f = Projects.file(a.id) { return f }
        guard a.url.hasPrefix("http") || a.url.hasPrefix("/"), let u = Hosts.media(a.url) else { throw APIError(status: 404, message: "ฟุตเทจต้นฉบับของโปรเจกต์นี้ไม่ได้อยู่ในเครื่องนี้ เปิดหน้านี้ในเครื่องที่ใช้ตัดคลิปแล้วลองใหม่") }
        let failed = APIError(status: 0, message: "โหลดไฟล์ \(a.name) ไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองอีกครั้ง")
        guard let (tmp, res) = try? await URLSession.shared.download(from: u), (res as? HTTPURLResponse)?.statusCode == 200 else { throw failed }
        let ext = u.pathExtension.isEmpty ? (a.kind == .image ? "jpg" : a.kind == .audio ? "mp3" : "mp4") : u.pathExtension.lowercased()
        let named = URL.temporaryDirectory.appending(path: "\(a.id).\(ext)")
        try? FileManager.default.removeItem(at: named)
        do { try FileManager.default.moveItem(at: tmp, to: named) } catch { throw failed }
        return try await MediaFile.take(named, name: a.name, id: a.id, move: true).url
    }

    private static func name(_ a: MediaAsset, _ f: URL) -> String { URL(filePath: a.name).pathExtension.isEmpty ? "\(a.name).\(f.pathExtension)" : a.name }
    private static func plain(_ id: String) -> Bool { !id.isEmpty && id.count < 80 && id.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") } }
}

/// Opens a project the creator handed over: its footage first, then the editor.
struct OpenProject: View {
    let raw: [String: JSONValue]
    @State private var part: Double?
    @State private var work: Task<Void, Never>?
    @State private var asking = false
    /// opened before, and worked on since: the person chooses which of the two to open, and both stay
    private var changed: String? {
        guard let id = raw["id"]?.string else { return nil }
        if let p = Projects.shared.open(id) { return JSONValue.object(raw).decoded(Project.self)?.isSameWork(as: p) == true ? nil : id }
        return Projects.shared.sync.kept(id) ? id : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let part {
                ProgressLine("กำลังโหลดฟุตเทจ", part)
                TextLink("ยกเลิก") { work?.cancel(); self.part = nil }
            } else { Button("เปิดโปรเจกต์ใน Edity") { if changed == nil { open() } else { asking = true } }.buttonStyle(.ink) }
        }
        .confirmationDialog("คุณแก้โปรเจกต์นี้ไว้แล้ว", isPresented: $asking, titleVisibility: .visible) {
            Button("เปิดอันที่แก้ไว้") { if let id = changed { Router.shared.cover = .editor(.project(id: id)) } }
            Button("เปิดฉบับที่ครีเอเตอร์ส่งมา", action: open)
            Button("ยังก่อน", role: .cancel) {}
        } message: { Text("ฉบับที่ส่งมาจะเปิดเป็นอีกโปรเจกต์ ที่แก้ไว้ยังอยู่เหมือนเดิม") }
        .onDisappear { work?.cancel() }
    }

    private func open() {
        part = 0
        work = Task {
            do {
                let id = try await ProjectHandoff.take(raw) { if part != nil { part = $0 } }
                guard !Task.isCancelled else { return }
                Router.shared.cover = .editor(.project(id: id))
            } catch { if !Task.isCancelled { Problem.show(error) } }
            part = nil
        }
    }
}
