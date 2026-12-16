import CoreGraphics
import Foundation
import Metal
import QuartzCore

/// Draws the project for the player, off the main thread, one frame at a time. Asking again while it draws only keeps the newest wish.
final class PreviewEngine: @unchecked Sendable {
    struct Wish {
        var project: Project
        var time: Double
        var playing: Bool
        /// px of the canvas
        var size: CGSize
        /// where the picture lies on the layer, in px of the layer
        var place: CGRect
        var corner: CGFloat
    }

    let kit: RenderKit
    private let renderer: FrameRenderer
    private let queue = DispatchQueue(label: "edity.preview", qos: .userInteractive)
    private var feed: PreviewFeed!
    private let lock = NSLock()
    private var wish: Wish?
    private var drawing = false
    private var late: CFTimeInterval?
    /// something of this project was on screen already
    private var shown = false
    private weak var layer: CAMetalLayer?
    private var boxes: [LayerBox] = []
    /// called on any thread when something that was missing is there
    var onNews: (@Sendable () -> Void)?
    /// the boxes changed
    var onBoxes: (@Sendable ([LayerBox]) -> Void)?

    init?(_ layer: CAMetalLayer) {
        guard let kit = RenderKit.shared, let renderer = FrameRenderer(kit) else { return nil }
        (self.kit, self.renderer, self.layer) = (kit, renderer, layer)
        layer.device = kit.device
        layer.pixelFormat = .bgra8Unorm
        layer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        layer.framebufferOnly = true
        layer.isOpaque = false
        layer.maximumDrawableCount = 3
        feed = PreviewFeed(kit, queue: queue) { [weak self] in self?.onNews?() }
    }

    func show(_ w: Wish) {
        let start = lock.withLock {
            wish = w
            if drawing { return false }
            drawing = true
            return true
        }
        if start { queue.async { self.run() } }
    }

    private func run() {
        while true {
            let next: Wish? = lock.withLock {
                let w = wish
                wish = nil
                if w == nil { drawing = false }
                return w
            }
            guard let next else { return }
            autoreleasepool { draw(next) }
        }
    }

    private func draw(_ w: Wish) {
        if w.project.clips.isEmpty { return clear() }
        let ready = feed.aim(w.project, at: w.time, playing: w.playing, frame: w.size)
        if !ready {
            // a moment's wait keeps the last picture instead of a black one; the first picture is worth a longer one
            let now = CACurrentMediaTime(), patience = shown ? 0.35 : 4
            if late == nil { late = now }
            if now - late! < patience {
                if !w.playing { queue.asyncAfter(deadline: .now() + patience + 0.01) { [weak self] in self?.onNews?() } }
                return
            }
        } else { late = nil }
        guard let layer, layer.drawableSize.width > 1, let work = kit.queue.makeCommandBuffer(), let canvas = renderer.draw(w.project, at: w.time, size: w.size, from: feed, into: work) else { return }
        // in shares of the frame, so they stay true when the canvas changes size
        let seen = renderer.boxes.map { LayerBox(id: $0.id, centre: CGPoint(x: $0.centre.x / w.size.width, y: $0.centre.y / w.size.height), size: CGSize(width: $0.size.width / w.size.width, height: $0.size.height / w.size.width), rotation: $0.rotation) }
        if seen != boxes {
            boxes = seen
            onBoxes?(seen)
        }
        guard let drawable = layer.nextDrawable(), let pen = Painter(kit, work, drawable.texture, clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else {
            work.commit()
            renderer.done(canvas)
            return
        }
        let r = w.place
        let m = CGAffineTransform(a: r.width, b: 0, c: 0, d: r.height, tx: r.minX, ty: r.minY)
        let unit = CGRect(x: 0, y: 0, width: 1, height: 1)
        if w.corner > 0 {
            // the rounded card: measured in layer px, filled from the canvas
            pen.quad(.layer, r, shape: ShapeData(.round(r, w.corner)), textures: [canvas], soft: false)
        } else { pen.quad(.layer, unit, m, textures: [canvas], soft: false) }
        pen.end()
        work.present(drawable)
        work.commit()
        renderer.done(canvas)
        shown = true
    }

    /// an empty project leaves the stage as it is drawn behind this layer
    private func clear() {
        guard shown else { return }
        shown = false
        guard let drawable = layer?.nextDrawable(), let work = kit.queue.makeCommandBuffer(), let pen = Painter(kit, work, drawable.texture, clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else { return }
        pen.end()
        work.present(drawable)
        work.commit()
    }

    /// files of these assets arrived or changed
    func forget(_ ids: Set<String>) { queue.async { self.feed.forget(ids) } }
    func rest() { queue.async { self.feed.close() } }
}
