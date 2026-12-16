import SwiftUI
import UIKit

/// The picture. One finger moves what is picked or pulls its handles, two fingers zoom and move the picture itself, a tap picks a layer.
struct StagePicture: UIViewRepresentable {
    let model: EditorModel
    let stage: StageState
    var corner: CGFloat = 20

    func makeUIView(context: Context) -> StageView { StageView(model, stage) }
    func updateUIView(_ v: StageView, context: Context) {
        v.corner = corner
        v.mark()
    }
    static func dismantleUIView(_ v: StageView, coordinator: ()) { v.end() }
}

final class StageView: UIView, UIGestureRecognizerDelegate {
    override class var layerClass: AnyClass { CAMetalLayer.self }

    private let model: EditorModel
    private let stage: StageState
    private var engine: PreviewEngine?
    private var link: CADisplayLink?
    private var dirty = true
    private var idle = 0
    var corner: CGFloat = 20

    private enum Grab { case move(Clip, Double), scale(Clip, Double, CGFloat), turn(Clip, Double, CGFloat), mask(Clip, CGPoint), maskSize(Clip), none }
    private var grab = Grab.none
    private var from = CGPoint.zero
    /// where the finger came down: a pan only starts some way from there
    private var down = CGPoint.zero
    private var pinchFrom: CGFloat = 1

    init(_ model: EditorModel, _ stage: StageState) {
        (self.model, self.stage) = (model, stage)
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false
        isMultipleTouchEnabled = true
        engine = PreviewEngine(layer as! CAMetalLayer)
        engine?.onNews = { [weak self] in Task { @MainActor in self?.mark() } }
        engine?.onBoxes = { [weak stage] b in Task { @MainActor in stage?.boxes = b } }
        model.redraw = { [weak self] in self?.mark() }
        model.reread = { [weak self] ids in
            self?.engine?.forget(ids)
            self?.mark()
        }

        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        let twice = UITapGestureRecognizer(target: self, action: #selector(tappedTwice))
        twice.numberOfTapsRequired = 2
        let one = UIPanGestureRecognizer(target: self, action: #selector(dragged))
        one.maximumNumberOfTouches = 1
        let two = UIPanGestureRecognizer(target: self, action: #selector(slid))
        two.minimumNumberOfTouches = 2
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
        for g in [tap, twice, one, two, pinch] as [UIGestureRecognizer] {
            g.delegate = self
            addGestureRecognizer(g)
        }
        let l = CADisplayLink(target: Beat(self), selector: #selector(Beat.beat))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        l.add(to: .main, forMode: .common)
        link = l
        NotificationCenter.default.addObserver(self, selector: #selector(left), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(back), name: UIApplication.willEnterForegroundNotification, object: nil)
        isAccessibilityElement = true
        accessibilityLabel = "ภาพตัวอย่างคลิป"
    }
    required init?(coder: NSCoder) { nil }

    /// the display link keeps its target alive: this one lets the view go
    private final class Beat {
        weak var view: StageView?
        init(_ v: StageView) { view = v }
        @MainActor @objc func beat() { view?.beat() }
    }

    func end() {
        link?.invalidate()
        link = nil
        engine?.rest()
        (model.redraw, model.reread) = (nil, nil)
    }

    @objc private func left() {
        model.pause()
        model.saveNow()
        engine?.rest()
    }
    @objc private func back() { mark() }

    func mark() {
        dirty = true
        idle = 0
        link?.isPaused = false
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let scale = window?.screen.scale ?? traitCollection.displayScale
        (layer as! CAMetalLayer).drawableSize = CGSize(width: max(1, bounds.width * scale), height: max(1, bounds.height * scale))
        if stage.area != bounds.size { Task { self.stage.area = self.bounds.size; self.mark() } }
        mark()
    }

    private func beat() {
        if model.playing { model.tick() } else if !dirty {
            idle += 1
            if idle > 20 { link?.isPaused = true }
            return
        }
        dirty = false
        guard bounds.width > 4, let engine else { return }
        let scale = layer.contentsScale > 1 ? layer.contentsScale : traitCollection.displayScale
        let full = model.project.aspectRatio.frame, f = stage.frame(full)
        guard f.width > 1 else { return }
        // as many px as show, never more than the export has
        let s = min(1, f.width * scale / full.width)
        let size = CGSize(width: max(2, (full.width * s / 2).rounded() * 2), height: max(2, (full.height * s / 2).rounded() * 2))
        let drawn = (layer as! CAMetalLayer).drawableSize.width / bounds.width
        engine.show(.init(project: posed, time: shown, playing: model.playing, size: size, place: f.applying(.init(scaleX: drawn, y: drawn)), corner: stage.isFit ? corner * drawn : 0))
    }

    /// On its very first frame a layer is still small, clear or black. The picked one stands there as it will look, so it can be seen and held.
    private var posed: Project {
        let p = model.project
        guard !model.playing, let c = model.clip, abs(model.time - c.start) < 0.02, c.animationIn != nil || c.transition != nil else { return p }
        return TimelineOps.change(p, c.id) { ($0.animationIn, $0.transition) = (nil, nil) }
    }

    /// at the very end the last frame stays
    private var shown: Double { min(model.time, max(0, model.length - 0.0005)) }

    // MARK: fingers

    private var shape: CGSize { model.project.aspectRatio.frame }
    private var place: CGRect { stage.frame(shape) }
    private var picked: LayerBox? { model.clip.flatMap { c in stage.boxes.first { $0.id == c.id } }?.on(place) }

    func gestureRecognizer(_ a: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith b: UIGestureRecognizer) -> Bool { a is UIPinchGestureRecognizer || b is UIPinchGestureRecognizer }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.phase == .began { down = touch.location(in: self) }
        return true
    }

    private func layer(at p: CGPoint, _ wanted: (Clip) -> Bool = { _ in true }) -> Clip? {
        stage.boxes.reversed().first { b in b.on(place).contains(p, slack: 6) && model.project.clip(b.id).map(wanted) ?? false }.flatMap { model.project.clip($0.id) }
    }

    @objc private func tapped(_ g: UITapGestureRecognizer) {
        let p = g.location(in: self)
        if model.picking { return pickColour(at: p) }
        guard let hit = layer(at: p) else { return model.select([]) }
        if model.choosing || model.selection != [hit.id] { model.tap(hit.id) } else { model.select([]) }
    }

    @objc private func tappedTwice(_ g: UITapGestureRecognizer) {
        guard let hit = layer(at: g.location(in: self)), hit.isText else { return }
        model.select([hit.id])
        model.open(.text)
    }

    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
        switch g.state {
        case .began: pinchFrom = stage.zoom
        case .changed:
            stage.zoom(to: pinchFrom * g.scale, around: g.location(in: self))
            mark()
        default:
            stage.settle()
            mark()
        }
    }

    @objc private func slid(_ g: UIPanGestureRecognizer) {
        stage.move(by: g.translation(in: self))
        g.setTranslation(.zero, in: self)
        mark()
    }

    static let reach: CGFloat = 26

    private func near(_ a: CGPoint, _ b: CGPoint) -> Bool { hypot(a.x - b.x, a.y - b.y) < Self.reach }

    private func begin(at p: CGPoint) -> Grab {
        let t = model.time
        if let c = model.clip, !model.project.isLocked(c), let box = picked {
            let lt = c.inner(t)
            if model.panel == .clip, model.tab == .adjust, let m = c.mask {
                let r = MaskShape(m, c, box)
                if near(p, r.corner) { return .maskSize(c) }
                if r.box.contains(p) { return .mask(c, CGPoint(x: m.x, y: m.y)) }
            }
            if c.isPlaced {
                let d = StageHandles(box, in: bounds)
                if near(p, d.scale) { return .scale(c, lt, max(8, hypot(p.x - box.centre.x, p.y - box.centre.y))) }
                if near(p, d.turn) { return .turn(c, lt, atan2(p.y - box.centre.y, p.x - box.centre.x)) }
                if box.contains(p, slack: 10) { return .move(c, lt) }
            }
        }
        let main = model.project.main.id
        if let hit = layer(at: p, { $0.trackId != main && $0.isPlaced }), !model.project.isLocked(hit) {
            model.select([hit.id])
            return .move(hit, hit.inner(t))
        }
        return .none
    }

    @objc private func dragged(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began:
            let moved = g.translation(in: self), now = g.location(in: self)
            from = CGPoint(x: now.x - moved.x, y: now.y - moved.y)
            grab = begin(at: down)
            if case .none = grab { return }
            // the moment a value is written to must stand still
            if let c = model.clip, !(c.keys ?? [:]).isEmpty { model.pause() }
            model.beginGesture()
            stage.dragging = true
        case .changed: drag(to: g.location(in: self))
        default:
            if case .none = grab { return }
            if g.state == .ended { model.endGesture() } else { model.cancelGesture() }
            (grab, stage.dragging, stage.guideX, stage.guideY) = (.none, false, false, false)
        }
    }

    private func drag(to p: CGPoint) {
        let f = place
        switch grab {
        case .none: break
        case .move(let c, let lt):
            let was = Keyframes.place(c, at: lt)
            var x = was.x + (p.x - from.x) / f.width, y = was.y + (p.y - from.y) / f.height
            let (gx, gy) = (abs(x - 0.5) < 0.012, abs(y - 0.5) < 0.012)
            if gx { x = 0.5 }
            if gy { y = 0.5 }
            if gx && !stage.guideX || gy && !stage.guideY { Haptic.pick() }
            (stage.guideX, stage.guideY) = (gx, gy)
            write(c, lt, ["x": x, "y": y])
        case .scale(let c, let lt, let start):
            guard let box = picked else { return }
            let now = hypot(p.x - box.centre.x, p.y - box.centre.y)
            write(c, lt, ["scale": (Keyframes.place(c, at: lt).scale * now / start).clamped(0.1...6)])
        case .turn(let c, let lt, let start):
            guard let box = picked else { return }
            var deg = Keyframes.place(c, at: lt).rotation + (atan2(p.y - box.centre.y, p.x - box.centre.x) - start) * 180 / .pi
            deg = deg.remainder(dividingBy: 360)
            let quarter = (deg / 90).rounded() * 90
            if abs(deg - quarter) < 3 {
                if Keyframes.shown(model.project.clip(c.id) ?? c, "rotation", at: lt) != quarter { Haptic.pick() }
                deg = quarter
            }
            write(c, lt, ["rotation": deg.rounded()])
        case .mask(let c, let was):
            guard let box = picked else { return }
            let a = box.inner(from), b = box.inner(p)
            let dx = (b.x - a.x) / box.size.width * (c.flipH == true ? -1 : 1), dy = (b.y - a.y) / box.size.height * (c.flipV == true ? -1 : 1)
            model.change(c.id, live: true) {
                $0.mask?.x = (was.x + dx).clamped(0...1)
                $0.mask?.y = (was.y + dy).clamped(0...1)
            }
        case .maskSize(let c):
            guard let box = picked, let m = c.mask else { return }
            let r = MaskShape(m, c, box), q = box.inner(p), mid = box.inner(r.box.centre)
            model.change(c.id, live: true) {
                $0.mask?.w = (abs(q.x - mid.x) * 2 / box.size.width).clamped(0.02...1.5)
                $0.mask?.h = (abs(q.y - mid.y) * 2 / box.size.height).clamped(0.02...1.5)
            }
        }
    }

    private func write(_ c: Clip, _ lt: Double, _ values: [String: Double]) {
        model.live { p in TimelineOps.change(p, c.id) { $0 = Keyframes.write($0, at: lt, values) } }
    }

    /// the colour under the finger, from the frame as it is without the key
    private func pickColour(at p: CGPoint) {
        guard let c = model.clip, place.contains(p) else { return }
        let x = (p.x - place.minX) / place.width, y = (p.y - place.minY) / place.height
        let project = TimelineOps.change(model.project, c.id) { $0.chroma = nil }
        model.picking = false
        Task {
            guard let image = await VideoExport.still(of: project, at: model.time, size: shape), let colour = image.mean(x, y) else { return model.say("อ่านสีจากภาพไม่ได้", .bad) }
            Haptic.tap()
            model.change(c.id) {
                var k = $0.chroma ?? .first
                k.color = colour
                $0.chroma = k
            }
            model.say("ลบสี \(colour) แล้ว ถ้ายังเหลือขอบให้เพิ่ม “ช่วงสีที่ลบ”")
        }
    }
}

private extension CGImage {
    /// the mean of 3 by 3 px, as #rrggbb
    func mean(_ x: CGFloat, _ y: CGFloat) -> String? {
        guard let b = Bitmap(width: 3, height: 3) else { return nil }
        b.context.translateBy(x: -(x * CGFloat(width) - 1.5).rounded(), y: CGFloat(height) - (y * CGFloat(height) - 1.5).rounded())
        b.context.scaleBy(x: 1, y: -1)
        b.context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        let px = b.data.assumingMemoryBound(to: UInt8.self)
        var sum = [0, 0, 0]
        for row in 0..<3 { for col in 0..<3 { for c in 0..<3 { sum[c] += Int(px[row * b.rowBytes + col * 4 + c]) } } }
        return String(format: "#%02x%02x%02x", sum[2] / 9, sum[1] / 9, sum[0] / 9)
    }
}
