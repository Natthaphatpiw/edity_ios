import CoreGraphics
import Foundation
import Metal

/// Pictures for the player. Clips about to come on are opened early, so a cut does not stutter. Lives on the drawing queue.
final class PreviewFeed: FrameSources {
    private enum Opened { case waiting, ready(VideoFile), failed }

    private let textures: FrameTextures
    let stills: StillStore
    private let queue: DispatchQueue
    private var files: [String: Opened] = [:]
    private var streams: [String: ClipStream] = [:]
    private var turn = 0
    /// a frame or a file came in: draw again
    private let arrived: @Sendable () -> Void

    init(_ kit: RenderKit, queue: DispatchQueue, arrived: @escaping @Sendable () -> Void) {
        (textures, self.queue, self.arrived) = (FrameTextures(kit), queue, arrived)
        stills = StillStore(kit, side: 1600, find: AssetFiles.data)
    }

    /// Points every clip around `t` at its moment. True when all that show now have their frame.
    func aim(_ p: Project, at t: Double, playing: Bool, frame: CGSize) -> Bool {
        turn += 1
        var all = true
        let hidden = Set(p.tracks.filter(\.hidden).map(\.id))
        for c in p.clips where c.isVideo && !hidden.contains(c.trackId) && c.end > t && c.start <= t + (playing ? 1.2 : 0) {
            guard let a = p.asset(c.assetId) else { continue }
            switch files[a.id] {
            case .ready(let file):
                let need = ExportFeed.need(c, file, side: max(frame.width, frame.height), frame: frame)
                let now = c.start <= t
                if let old = streams[c.id], old.file !== file || (old.side < need / 1.5 && !playing) {
                    old.close()
                    streams[c.id] = nil
                }
                let s = streams[c.id] ?? {
                    let s = ClipStream(file, side: need, arrived: arrived)
                    streams[c.id] = s
                    return s
                }()
                s.used = turn
                let at = now ? c.sourceTime(t) : c.from
                s.aim(at, playing: playing)
                if now, !s.isReady(at: at) { all = false }
            case .waiting: if c.start <= t { all = false }
            case .failed: break
            case nil:
                if c.start <= t { all = false }
                open(a)
            }
        }
        // decoders are few: the clips left longest ago give theirs back
        if streams.count > 5 {
            for (id, s) in streams.sorted(by: { $0.value.used < $1.value.used }).prefix(streams.count - 5) where s.used < turn {
                s.close()
                streams[id] = nil
            }
        }
        textures.flush()
        return all
    }

    private func open(_ a: MediaAsset) {
        files[a.id] = .waiting
        Task { [queue, weak self, arrived] in
            var file: VideoFile?
            if await AssetFiles.fetch(a), let url = AssetFiles.url(a) { file = try? await VideoFile.open(url) }
            let got: Opened = file.map { .ready($0) } ?? .failed
            queue.async { self?.files[a.id] = got }
            arrived()
        }
    }

    func video(_ clip: Clip, _ asset: MediaAsset, at source: Double) -> PictureSource? {
        guard let s = streams[clip.id], let buffer = s.frame(at: min(source, s.file.seconds)) else { return nil }
        return textures.source(buffer, turn: s.file.turn, natural: s.file.natural)
    }

    func image(_ asset: MediaAsset) -> PictureSource? { stills.picture(asset) }

    /// the app left the screen: decoders stop working there and must be made anew
    func close() {
        streams.values.forEach { $0.close() }
        streams = [:]
    }

    func forget(_ ids: Set<String>) {
        for id in ids { files[id] = nil }
        stills.forget()
        close()
    }
}
