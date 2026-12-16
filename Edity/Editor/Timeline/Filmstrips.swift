import AVFoundation
import ImageIO
import UIKit

/// The small pictures on the clips: frames of a video at round moments, so zooming and trimming find them again, and one picture of a still.
@MainActor
final class Filmstrips {
    nonisolated static let side = 132.0
    private struct Strip { var frames: [Int: CGImage] = [:]; var wanted: [Int] = []; var working = false; var maker: AVAssetImageGenerator? }
    private var strips: [String: Strip] = [:]
    private var stills: [String: CGImage?] = [:]
    /// pictures arrived
    var onNews: (() -> Void)?
    private var told = false

    /// Seconds between two pictures of a strip where one picture covers `span` seconds of the file.
    private static func step(_ span: Double) -> Int { Int(pow(2, floor(log2(max(0.125, span)))) * 1000) }

    /// the frame for `at` seconds of the file, or the closest one that is there while it is read
    func frame(_ a: MediaAsset, at: Double, span: Double) -> CGImage? {
        let step = Self.step(span), key = Int(max(0, at) * 1000) / step * step
        var s = strips[a.id] ?? Strip()
        if let hit = s.frames[key] { return hit }
        if !s.wanted.contains(key) {
            s.wanted.append(key)
            if s.wanted.count > 48 { s.wanted.removeFirst() }
        }
        let start = !s.working
        s.working = true
        strips[a.id] = s
        if start { Task { await read(a, step: Double(step) / 1000) } }
        return s.frames.min { abs($0.key - key) < abs($1.key - key) }?.value
    }

    private func read(_ a: MediaAsset, step: Double) async {
        guard let url = AssetFiles.url(a) else {
            strips[a.id]?.working = false
            strips[a.id]?.wanted = []
            return
        }
        let maker = strips[a.id]?.maker ?? {
            let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            g.appliesPreferredTrackTransform = true
            g.maximumSize = CGSize(width: Self.side * 2, height: Self.side * 2)
            return g
        }()
        strips[a.id]?.maker = maker
        let slack = CMTime(seconds: min(1, step / 2), preferredTimescale: 600)
        (maker.requestedTimeToleranceBefore, maker.requestedTimeToleranceAfter) = (slack, slack)
        // the newest wish first: that is what is on screen
        while let key = strips[a.id]?.wanted.popLast() {
            let at = min(Double(key) / 1000, max(0, a.duration - 0.05))
            guard let image = try? await maker.image(at: CMTime(seconds: at, preferredTimescale: 600)).image else { continue }
            if strips[a.id]?.frames.count ?? 0 > 240 { strips[a.id]?.frames = [:] }
            strips[a.id]?.frames[key] = image
            tell()
        }
        strips[a.id]?.working = false
    }

    func still(_ a: MediaAsset) -> CGImage? {
        if let hit = stills[a.id] { return hit }
        stills[a.id] = .some(nil)
        Task {
            let image = await Task.detached(priority: .utility) { Self.small(a) }.value
            if image == nil, !AssetFiles.has(a) { stills[a.id] = nil } else { stills[a.id] = image }
            if image != nil { tell() }
        }
        return nil
    }

    nonisolated private static func small(_ a: MediaAsset) -> CGImage? {
        if let card = SlotCard.image(a) { return card }
        guard let data = AssetFiles.data(a), let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side * 2] as CFDictionary)
    }

    /// one picture of a file, for a shelf
    static func one(_ a: MediaAsset) async -> CGImage? {
        guard a.isVideo else { return await Task.detached(priority: .utility) { small(a) }.value }
        guard let url = AssetFiles.url(a) else { return nil }
        let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        g.appliesPreferredTrackTransform = true
        g.maximumSize = CGSize(width: side * 3, height: side * 3)
        return try? await g.image(at: CMTime(seconds: min(0.5, a.duration / 2), preferredTimescale: 600)).image
    }

    /// several at once make one redraw
    private func tell() {
        guard !told else { return }
        told = true
        Task {
            try? await Task.sleep(for: .milliseconds(60))
            told = false
            onNews?()
        }
    }

    func forget() { strips = [:]; stills = [:] }
}
