import CoreVideo
import Foundation
import Metal

/// Pictures for the export: every clip is read forwards from its first frame, and the exact frame is waited for.
final class ExportFeed: FrameSources {
    private final class Run {
        let file: VideoFile
        let reader: FrameReader?
        var now: FrameReader.Frame?
        var next: FrameReader.Frame?
        init(_ file: VideoFile, from: Double, side: Double?) {
            self.file = file
            reader = file.reader(from: from, side: side)
            now = reader?.next()
            next = reader?.next()
        }
    }

    private let files: [String: VideoFile]
    private let stills: StillStore
    private let textures: FrameTextures
    private var runs: [String: Run] = [:]
    /// px of the frame's longest side times this are enough for an unscaled clip
    private let side: Double

    private let frame: CGSize
    /// the first moment asked for: one frame in the middle of a clip does not read the clip from its start
    private let first: Double

    private init(_ files: [String: VideoFile], _ kit: RenderKit, frame: CGSize, first: Double) {
        let side = max(frame.width, frame.height)
        (self.files, textures, self.side, self.frame, self.first) = (files, FrameTextures(kit), side, frame, first)
        stills = StillStore(kit, side: Int(max(1600, side * 1.34)), find: AssetFiles.data)
    }

    // Covers may omit unavailable clips. A saved movie must never silently lose a visible video.
    func validateVideoSources(in p: Project, until end: Double) throws {
        let hidden = Set(p.tracks.filter(\.hidden).map(\.id))
        for clip in p.clips where clip.isVideo && !hidden.contains(clip.trackId) && clip.start < end && clip.end > 0 {
            guard let id = clip.assetId, files[id] != nil else {
                throw APIError(status: 400, message: "อ่านภาพจากคลิปไม่ได้ ลองเลือกไฟล์ต้นฉบับอีกครั้ง")
            }
        }
    }

    /// Open available video files for the player, covers and movie export.
    static func open(_ p: Project, _ kit: RenderKit, size: CGSize, at first: Double = 0) async -> ExportFeed {
        var files: [String: VideoFile] = [:]
        for id in Set(p.clips.filter(\.isVideo).compactMap(\.assetId)) {
            guard let a = p.asset(id), let url = AssetFiles.url(a) else { continue }
            files[id] = try? await VideoFile.open(url)
        }
        return ExportFeed(files, kit, frame: size, first: first)
    }

    /// The longest side a clip's frames are needed at. Zoomed and cropped clips need more of the file.
    static func need(_ c: Clip, _ file: VideoFile, side: Double, frame: CGSize) -> Double {
        let cw = max(0.05, 1 - (c.crop?.left ?? 0) - (c.crop?.right ?? 0)), ch = max(0.05, 1 - (c.crop?.top ?? 0) - (c.crop?.bottom ?? 0))
        let shown = CGRect(origin: .zero, size: file.natural).applying(file.turn)
        let w = abs(shown.width) * cw, h = abs(shown.height) * ch
        guard w > 0, h > 0 else { return side }
        let fit = c.covers ? max(frame.width / w, frame.height / h) : min(frame.width / w, frame.height / h)
        let zoom = max(1, c.zoom?.map(\.scale).max() ?? 1) * max(0.1, c.keys?["scale"]?.map(\.v).max() ?? 0, c.place.scale)
        return max(abs(shown.width), abs(shown.height)) * fit * zoom * 1.1
    }

    func video(_ clip: Clip, _ asset: MediaAsset, at source: Double) -> PictureSource? {
        guard let file = files[asset.id] else { return nil }
        let run = runs[clip.id] ?? {
            // a clip asked for past the end of its file (it is going out under a transition) still finds its last frame
            let r = Run(file, from: min(max(clip.from, clip.sourceTime(first)), max(0, file.seconds - 0.25)), side: Self.need(clip, file, side: side, frame: frame))
            runs[clip.id] = r
            return r
        }()
        // half a tick of grace: times of 29.97 fps footage rarely land on the frame
        while let next = run.next, next.time <= source + 0.002 {
            run.now = next
            run.next = run.reader?.next()
        }
        return run.now.flatMap { textures.source($0.buffer, turn: file.turn, natural: file.natural) }
    }

    func image(_ asset: MediaAsset) -> PictureSource? { stills.picture(asset) }

    /// clips already over give their decoder back
    func close(before t: Double, _ p: Project) {
        let cuts = Cuts(p)
        for id in runs.keys where (p.clip(id).map(cuts.shownUntil) ?? 0) <= t { runs[id] = nil }
        textures.flush()
        stills.next()
    }
}
