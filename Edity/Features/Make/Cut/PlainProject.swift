import Foundation

/// The project a cut starts from, as the web's editor makes one: the clips end to end on the main track, nothing else.
enum PlainProject {
    static func make(_ name: String, aspect: AspectRatio, clips: [MediaFile], bin: [(MediaFile, String)] = []) -> Project {
        let id = MediaFile.newId, main = id("trk")
        var p = Project(id: id("prj"), name: name, aspectRatio: aspect, fps: 30, background: "#000000")
        p.tracks = [TimelineTrack(id: main, kind: "video", name: "วิดีโอหลัก"), TimelineTrack(id: id("trk"), kind: "audio", name: "เสียง")]
        p.assets = clips.map { asset($0) } + bin.map { asset($0.0, note: $0.1) }
        var at = 0.0
        for f in clips {
            var c = Clip(type: f.kind == .image ? "image" : "video", id: id("clp"), trackId: main, start: at, duration: f.kind == .image ? 3 : max(0.05, f.duration), name: f.name, assetId: f.id)
            c.transform = LayerTransform(x: 0.5, y: 0.5, scale: 1, rotation: 0, opacity: 1)
            c.fit = "cover"
            c.filter = FilterSettings(preset: "none", brightness: 1, contrast: 1, saturation: 1)
            if f.kind != .image { c.trimStart = 0; c.speed = 1; c.volume = 1; c.muted = false; c.fadeIn = 0; c.fadeOut = 0 }
            p.clips.append(c)
            at += c.duration
        }
        return p
    }

    static func asset(_ f: MediaFile, note: String = "") -> MediaAsset {
        var a = MediaAsset(id: f.id, kind: MediaKind(rawValue: f.kind.rawValue), name: f.name, duration: f.duration, width: f.width, height: f.height, source: "upload")
        if f.kind != .image { a.hasAudio = f.hasAudio }
        let words = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !words.isEmpty { a.userPrompt = String(words.prefix(CutOrder.noteLimit)) }
        return a
    }
}

/// `/v1/edit/…`: what lies between the AI stages, worked out on the server with the web's own code. No AI, no credits.
enum EditStep {
    static func run(_ name: String, _ body: JSONObject) async throws -> JSONValue { try await API.send("POST", "/v1/edit/\(name)", JSONValue.object(body), timeout: 60) }

    /// a project on its way out: numbers and names only, no pictures of the footage
    static func slim(_ p: Project) -> JSONValue {
        var p = p
        p.assets = p.assets.map { var a = $0; a.thumbnail = nil; a.gemini = nil; if a.source == "upload" { a.url = "" }; return a }
        return JSONValue(encoding: p) ?? .null
    }
}
