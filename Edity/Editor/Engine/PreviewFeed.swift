import CoreGraphics
import Foundation
import Metal
import os

/// Pictures for the player. Clips about to come on are opened early, so a cut does not stutter. Lives on the drawing queue.
final class PreviewFeed: FrameSources {
    private enum Opened: Sendable { case waiting(UUID), ready(VideoFile), failed }

    private let textures: FrameTextures
    let stills: StillStore
    private let files = OSAllocatedUnfairLock(initialState: [String: Opened]())
    private var streams: [String: ClipStream] = [:]
    private var turn = 0
    /// a frame or a file came in: draw again
    private let arrived: @Sendable () -> Void

    init(_ kit: RenderKit, arrived: @escaping @Sendable () -> Void) {
        (textures, self.arrived) = (FrameTextures(kit), arrived)
        stills = StillStore(kit, side: 1600, find: AssetFiles.data)
    }

    /// Points every clip around `t` at its moment. True when all that show now have their frame.
    func aim(_ p: Project, at t: Double, playing: Bool, frame: CGSize) -> Bool {
        turn += 1
        stills.next()
        var all = true
        let hidden = Set(p.tracks.filter(\.hidden).map(\.id))
        // a clip going out stays on screen until the transition into the next clip is over
        let cuts = Cuts(p)
        for c in p.clips where c.isVideo && !hidden.contains(c.trackId) && cuts.shownUntil(c) > t && c.start <= t + (playing ? 1.2 : 0) {
            guard let a = p.asset(c.assetId) else { continue }
            let opened = files.withLock { $0[a.id] }
            switch opened {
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
            // no file: nothing stands in for it, not even what another project showed under this clip's id
            case .failed: streams.removeValue(forKey: c.id)?.close()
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
        let request = UUID()
        files.withLock { $0[a.id] = .waiting(request) }
        Task { [files, arrived] in
            var file: VideoFile?
            if await AssetFiles.fetch(a), let url = AssetFiles.url(a) { file = try? await VideoFile.open(url) }
            let got: Opened = file.map { .ready($0) } ?? .failed
            // A clip may have been removed or replaced while its file was opening.
            let current = files.withLock { state in
                guard case .waiting(request) = state[a.id] else { return false }
                state[a.id] = got
                return true
            }
            if current { arrived() }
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
        files.withLock { state in for id in ids { state[id] = nil } }
        stills.forget()
        close()
    }
}
