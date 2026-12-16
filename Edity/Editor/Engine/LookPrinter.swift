import CoreGraphics
import Foundation
import Metal

/// Draws the samples of text looks with the renderer of the video, so a sample is what comes out.
actor LookPrinter {
    static let shared = LookPrinter()
    private var renderer: FrameRenderer?
    private var made: [String: CGImage] = [:]

    private final class NoPictures: FrameSources {
        func video(_ clip: Clip, _ asset: MediaAsset, at source: Double) -> PictureSource? { nil }
        func image(_ asset: MediaAsset) -> PictureSource? { nil }
    }

    /// `words` filling a strip of `size` px on `ground`
    func picture(_ look: EditorCatalog.TextLook, _ words: String, lit: [String] = [], size: CGSize, ground: String) -> CGImage? {
        let key = "\(look.id) \(words) \(ground) \(Int(size.width))"
        if let hit = made[key] { return hit }
        if renderer == nil { renderer = FrameRenderer() }
        guard let renderer, let buffer = renderer.kit.queue.makeCommandBuffer() else { return nil }
        var style = look.style
        style.maxWidth = 3
        // the strip is as high as 1080 px of a frame would be
        let frame = 1080 * size.width / size.height
        let box = TextLayout(words, style, highlights: lit, frame: frame).box
        var place = LayerTransform.normal
        place.scale = min(frame * 0.88 / max(1, box.width), 1080 * 0.72 / max(1, box.height))
        var p = TimelineOps.create()
        p.background = ground
        p.clips = [Clip(type: "text", transform: place, id: "look", start: 0, duration: 1, text: words, style: style, highlights: lit)]
        if let row = p.tracks.first(where: { $0.kind == .text }) { p.clips[0].trackId = row.id }
        guard let canvas = renderer.draw(p, at: 0.5, size: size, from: NoPictures(), into: buffer) else { return nil }
        let image = renderer.kit.image(canvas, buffer)
        renderer.done(canvas)
        made[key] = image
        return image
    }
}
