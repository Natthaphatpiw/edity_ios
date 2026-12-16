import CoreGraphics
import Foundation

// The project as docs/EDITOR_FORMAT.md describes it, read with the defaults the website uses for a missing field.

extension LayerTransform {
    static let normal = LayerTransform(x: 0.5, y: 0.5, scale: 1, rotation: 0, opacity: 1)
}

extension FilterSettings {
    static let plain = FilterSettings(preset: "none", brightness: 1, contrast: 1, saturation: 1, temperature: 0, blur: 0, vignette: 0)

    /// any of the settings, the preset's name aside, away from neutral
    var isChanged: Bool {
        var a = self
        a.preset = "none"
        return a != .plain
    }
}

extension ClipMask {
    static let first = ClipMask(shape: "ellipse", x: 0.5, y: 0.5, w: 0.7, h: 0.7, feather: 0.1)
}

extension ChromaKey {
    static let first = ChromaKey(color: "#00b140", tolerance: 0.35, softness: 0.2, spill: 0.5)
}

extension Clip {
    var end: Double { start + duration }
    var isVideo: Bool { type == "video" }
    var isImage: Bool { type == "image" }
    var isAudio: Bool { type == "audio" }
    var isText: Bool { type == "text" }
    var isSticker: Bool { type == "sticker" }
    var isEffect: Bool { type == "effect" }
    /// a picture: video or still
    var isMedia: Bool { isVideo || isImage }
    /// sits somewhere in the frame and can be dragged there
    var isPlaced: Bool { !isAudio && !isEffect }
    var isCaption: Bool { isText && role == "caption" }
    /// has a file that runs: speed, trim, sound
    var runs: Bool { isVideo || isAudio }

    var place: LayerTransform { transform ?? .normal }
    var look: FilterSettings { filter ?? .plain }
    var rate: Double { (speed ?? 1) > 0 ? speed ?? 1 : 1 }
    var gain: Double { volume ?? 1 }
    var from: Double { trimStart ?? 0 }
    var isMuted: Bool { muted ?? false }
    var covers: Bool { fit != "contain" }
    var blending: BlendMode { blend ?? .normal }
    var stickerSize: Double { size ?? 160 }
    var strength: Double { intensity ?? 0.8 }

    /// seconds in the source file for a moment of the timeline
    func sourceTime(_ t: Double) -> Double { from + (t - start) * rate }
    /// a moment of the timeline as seconds from the clip's start, held inside the clip
    func inner(_ t: Double) -> Double { max(0, min(duration, t - start)) }
}

extension MediaAsset {
    var isVideo: Bool { kind == .video }
    var isImage: Bool { kind == .image }
    var isAudio: Bool { kind == .audio }
    var isPlaceholder: Bool { source == "placeholder" }
    var pixels: CGSize? {
        guard let width, let height, width > 0, height > 0 else { return nil }
        return CGSize(width: width, height: height)
    }
}

extension AspectRatio {
    /// the frame at 1080p
    var frame: CGSize {
        switch self {
        case .n34: CGSize(width: 1080, height: 1440)
        case .n11: CGSize(width: 1080, height: 1080)
        case .n45: CGSize(width: 1080, height: 1350)
        case .n169: CGSize(width: 1920, height: 1080)
        default: CGSize(width: 1080, height: 1920)
        }
    }

    /// 720p: two thirds, each side even
    var small: CGSize {
        let f = frame
        func even(_ v: CGFloat) -> CGFloat { (v * 2 / 3 / 2).rounded() * 2 }
        return CGSize(width: even(f.width), height: even(f.height))
    }

    /// in the website's order
    static let shapes: [(AspectRatio, String)] = [
        (.n916, "9:16 TikTok / Reels / Shorts"), (.n34, "3:4 Lemon8"), (.n11, "1:1 โพสต์สี่เหลี่ยม"), (.n45, "4:5 IG Feed"), (.n169, "16:9 YouTube"),
    ]
}

extension Project {
    /// the end of the last clip, sound included
    var length: Double { clips.reduce(0) { max($0, $1.end) } }
    var main: TimelineTrack { tracks.first { $0.kind == .video } ?? tracks.first ?? TimelineTrack(id: "", kind: .video) }
    var mainIndex: Int { tracks.firstIndex { $0.kind == .video } ?? 0 }
    func clip(_ id: String) -> Clip? { clips.first { $0.id == id } }
    func asset(_ id: String?) -> MediaAsset? { id.flatMap { i in assets.first { $0.id == i } } }
    func track(_ id: String) -> TimelineTrack? { tracks.first { $0.id == id } }
    func clips(on track: String) -> [Clip] { clips.filter { $0.trackId == track }.sorted { $0.start < $1.start } }
    func isLocked(_ clip: Clip) -> Bool { track(clip.trackId)?.locked ?? false }
    var frameRate: Double { fps > 0 ? fps : 30 }
    /// slots of a template still waiting for the user's footage
    var emptySlots: [MediaAsset] {
        let used = Set(clips.compactMap(\.assetId))
        return assets.filter { $0.isPlaceholder && used.contains($0.id) }.sorted { ($0.slot?.index ?? 0) < ($1.slot?.index ?? 0) }
    }
}
