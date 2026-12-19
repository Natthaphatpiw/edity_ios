import Foundation

/// New versions of a finished clip: the server lays out the project, this phone renders it, the library keeps the file.
enum ClipVersions {
    /// the clip as a file of this phone, for one piece of work; hand it to `forget` afterwards. Work that is done again after the app was
    /// closed gives an `id` of its own, so the copy of the last time is replaced
    static func footage(_ v: CreatorVideo, id: String = MediaFile.newId("ast"), progress: (@MainActor (Double) -> Void)? = nil) async throws -> MediaFile {
        let file = try await ClipLibrary.file(v, progress: progress)
        do { return try await MediaFile.take(file, name: file.lastPathComponent, id: id, move: true) }
        catch { throw APIError(status: 400, message: file.pathExtension == "webm" ? "iPhone เปิดไฟล์ WebM ไม่ได้ ทำขั้นนี้บนเว็บ หรืออัปโหลดคลิปเป็น MP4" : error.thai ?? "เปิดคลิปนี้ไม่ได้") }
    }
    static func forget(_ files: [MediaFile]) { for f in files { try? FileManager.default.removeItem(at: f.url) } }

    static func asset(_ f: MediaFile) -> MediaAsset {
        MediaAsset(id: f.id, kind: f.kind == .image ? "image" : "video", name: f.name, url: "", duration: f.duration, width: f.width, height: f.height, hasAudio: f.hasAudio, source: "upload")
    }

    /// the clip's project, when every file it uses is on this phone
    static func editable(_ v: CreatorVideo) -> Project? {
        guard let p: Project = v.projectJson.flatMap({ JSONValue.object($0).decoded() }), !p.clips.isEmpty else { return nil }
        return p.assets.allSatisfy { !$0.url.isEmpty || Projects.file($0.id) != nil } ? p : nil
    }

    /// what is said, from the captions of the project: pieces joined back into sentences
    static func lines(_ v: CreatorVideo) -> [ClipHearing.Line] {
        guard let p: Project = v.projectJson.flatMap({ JSONValue.object($0).decoded() }) else { return [] }
        var out: [ClipHearing.Line] = []
        for c in p.clips.filter({ $0.type == "text" && $0.role == "caption" }).sorted(by: { $0.start < $1.start }) {
            let text = (c.text ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
            guard !text.isEmpty else { continue }
            let end = c.start + c.duration
            if let last = out.last, c.start - last.to < 0.35, end - last.from <= 6 { out[out.count - 1].text += text; out[out.count - 1].to = end }
            else { out.append(.init(from: c.start, to: end, text: text)) }
        }
        return out
    }

    /// renders a project in full size and keeps the file next to the clip it came from
    static func keep(_ p: Project, title: String, label: String, of parent: CreatorVideo, progress: @escaping @MainActor @Sendable (Double, Bool) -> Void) async throws -> CreatorVideo {
        let url = try await VideoExport.run(project: p) { progress($0 * 0.8, false) }
        defer { try? FileManager.default.removeItem(at: url) }
        let file = try await MediaFile.measure(url, id: p.id, name: title + "." + url.pathExtension)
        return try await ClipLibrary.save(file, title: title, aspect: p.aspectRatio.rawValue, parent: parent.id, label: label) { progress(0.8 + $0 * 0.2, true) }
    }

    /// The copy a client sees: the whole clip, smaller, with words across the picture. The real file stays in the library.
    static func protected(_ v: CreatorVideo, mark: String, step: @escaping @MainActor @Sendable (String, Double) -> Void) async throws -> String {
        let f = try await footage(v) { step("กำลังโหลดคลิป", $0 * 0.2) }
        defer { forget([f]) }
        let shape = ClipShape.nearest(f.width, f.height), track = MediaFile.newId("trk")
        let clip = Clip(type: "video", transform: LayerTransform(x: 0.5, y: 0.5, scale: 1, rotation: 0, opacity: 1), fit: "contain", id: MediaFile.newId("clp"), trackId: track, start: 0, duration: f.duration, name: f.name, assetId: f.id, trimStart: 0, speed: 1, volume: 1, muted: false, fadeIn: 0, fadeOut: 0)
        let p = Project(id: MediaFile.newId("prj"), name: v.title, aspectRatio: AspectRatio(rawValue: shape), fps: 30, background: "#000000", tracks: [TimelineTrack(id: track, kind: "video", name: "วิดีโอหลัก")], clips: [clip], assets: [asset(f)])
        let url = try await VideoExport.run(project: p, size: ClipShape.size(shape, scale: 2.0 / 3), quality: .small, watermark: mark) { step("กำลังใส่ลายน้ำ", 0.2 + $0 * 0.5) }
        defer { try? FileManager.default.removeItem(at: url) }
        return try await Upload.file(url, as: .preview, name: v.title + "-preview." + url.pathExtension) { step("กำลังอัปโหลดตัวอย่าง", 0.7 + $0 * 0.28) }
    }

    private struct Made: Decodable { var projects: [Project]?; var project: Project? }

    struct Opening { var headline: String; var from: Double; var to: Double; var name: String }
    static func openings(_ clip: MediaFile, _ picks: [Opening], editable: Project?) async throws -> [Project] {
        var body: [String: JSONValue] = ["clip": JSONValue(encoding: asset(clip)) ?? .null]
        body["picks"] = .list(picks.map { ["headline": .string($0.headline), "from": .number($0.from), "to": .number($0.to), "name": .string($0.name)] })
        body["project"] = editable.flatMap { JSONValue(encoding: light($0)) }
        let m: Made = try await API.send("POST", "/v1/edit/openings", JSONValue.object(body))
        return try whole(m.projects, picks.count)
    }

    /// one filmed opening in front of the clip
    static func take(_ take: MediaFile, from: Double, to: Double, headline: String, lines: [ClipHearing.Line], body clip: MediaFile, bodyFrom: Double, name: String) async throws -> Project {
        let body: [String: JSONValue] = ["take": JSONValue(encoding: asset(take)) ?? .null, "body": JSONValue(encoding: asset(clip)) ?? .null, "bodyFrom": .number(bodyFrom), "ranges": [["from": .number(from), "to": .number(to)]], "silences": [],
                                         "lines": JSONValue(encoding: lines) ?? [], "headlines": [.string(headline)], "name": .string(name)]
        let m: Made = try await API.send("POST", "/v1/edit/takes", JSONValue.object(body))
        return try whole(m.projects, 1)[0]
    }

    static func lemon8(_ clip: MediaFile, editable: Project?, name: String) async throws -> Project {
        var body: [String: JSONValue] = ["name": .string(name)]
        if let p = editable { body["project"] = JSONValue(encoding: light(p)) } else { body["clip"] = JSONValue(encoding: asset(clip)) }
        let m: Made = try await API.send("POST", "/v1/edit/lemon8", JSONValue.object(body))
        return try whole(m.project.map { [$0] }, 1)[0]
    }

    /// a still filling 3:4 with the title over it, in the editor's "editorial" look
    static func cover(_ still: String, width: Double, height: Double, title: String) -> Project {
        struct Looks: Decodable { struct Look: Decodable { var id: String; var style: TextStyle }; var TEXT_PRESETS: [Look] }
        let track = MediaFile.newId("trk"), words = MediaFile.newId("trk"), middle = LayerTransform(x: 0.5, y: 0.5, scale: 1, rotation: 0, opacity: 1)
        var clips = [Clip(type: "image", transform: middle, fit: "cover", id: MediaFile.newId("clp"), trackId: track, start: 0, duration: 2, assetId: still)]
        let style = Bundle.main.url(forResource: "editor-catalog", withExtension: "json").flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Looks.self, from: $0) }?.TEXT_PRESETS.first { $0.id == "editorial-title" }?.style
        if !title.isEmpty, let style {
            var high = middle
            high.y = 0.24
            clips.append(Clip(type: "text", transform: high, id: MediaFile.newId("clp"), trackId: words, start: 0, duration: 2, role: "title", text: title, style: style))
        }
        return Project(id: MediaFile.newId("prj"), name: "cover", aspectRatio: "3:4", fps: 30, background: "#000000", tracks: [TimelineTrack(id: words, kind: "text", name: "ข้อความ"), TimelineTrack(id: track, kind: "video", name: "วิดีโอหลัก")],
                       clips: clips, assets: [MediaAsset(id: still, kind: "image", name: "cover", width: width, height: height, source: "upload")])
    }

    /// the API takes projects without the small pictures
    private static func light(_ p: Project) -> Project { var p = p; p.assets = p.assets.map { var a = $0; a.thumbnail = nil; a.gemini = nil; return a }; return p }
    private static func whole(_ l: [Project]?, _ n: Int) throws -> [Project] {
        guard let l, l.count == n else { throw APIError(status: 502, message: "จัดคลิปใหม่ไม่สำเร็จ ลองอีกครั้ง") }
        return l
    }
}
