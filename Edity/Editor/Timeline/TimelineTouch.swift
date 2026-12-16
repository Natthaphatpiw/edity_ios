import SwiftUI
import UIKit

/// Fingers on the timeline. Sideways moves through time, up and down through the rows; a grip trims; a long press lifts a clip; two fingers zoom.
struct TimelineTouch: UIViewRepresentable {
    let model: EditorModel
    let state: TimelineState

    func makeUIView(context: Context) -> TimelineTouchView { TimelineTouchView(model, state) }
    func updateUIView(_ v: TimelineTouchView, context: Context) {}
    static func dismantleUIView(_ v: TimelineTouchView, coordinator: ()) { v.stop() }
}

final class TimelineTouchView: UIView, UIGestureRecognizerDelegate {
    private let model: EditorModel
    private let state: TimelineState

    private enum Grab {
        case none, scrub(from: Double), rows(from: CGFloat)
        case pull(Clip, EditorModel.Pull, [Clip], snaps: [Double], off: Double)
        case key(Clip, t: Double)
    }
    private var grab = Grab.none
    private var finger = CGPoint.zero
    /// where the finger came down: a pan only starts some way from there
    private var down = CGPoint.zero
    private var speed = 0.0
    private var zoomFrom = 60.0
    private var link: CADisplayLink?
    private var last = 0.0
    private var snapped: Double?
    /// where among the clips of a closed-up main row the lifted clip would land
    private var slot: Int?

    init(_ model: EditorModel, _ state: TimelineState) {
        (self.model, self.state) = (model, state)
        super.init(frame: .zero)
        isMultipleTouchEnabled = true
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        let pan = UIPanGestureRecognizer(target: self, action: #selector(dragged))
        pan.maximumNumberOfTouches = 1
        let press = UILongPressGestureRecognizer(target: self, action: #selector(pressed))
        press.minimumPressDuration = 0.28
        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
        for g in [tap, pan, press, pinch] as [UIGestureRecognizer] {
            g.delegate = self
            addGestureRecognizer(g)
        }
        isAccessibilityElement = false
        accessibilityElementsHidden = true
    }
    required init?(coder: NSCoder) { nil }

    func stop() {
        link?.invalidate()
        link = nil
    }

    // a finger on the glass stops what still rolls
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        speed = 0
    }

    // MARK: what is under a point

    private enum Spot { case grip(Clip, EditorModel.Pull), key(Clip, Double), joint(Clip), clip(Clip), add, marker(Marker), ruler, lane }

    private var plan: TimelinePlan { TimelinePlan(model.project) }
    private func time(_ x: CGFloat) -> Double { model.time + (x - state.mid) / model.pps }
    private func x(_ t: Double) -> CGFloat { state.mid + (t - model.time) * model.pps }
    private func row(at y: CGFloat) -> TimelinePlan.Row? { plan.rows.first { $0.holds(y - TimelinePlan.ruler + state.lift) } }

    private func spot(_ at: CGPoint) -> Spot {
        if at.y < TimelinePlan.ruler + 4 {
            let near = (model.project.markers ?? []).min { abs(x($0.t) - at.x) < abs(x($1.t) - at.x) }
            if let near, abs(x(near.t) - at.x) < 18 { return .marker(near) }
            return .ruler
        }
        guard let r = row(at: at.y) else { return .lane }
        let here = model.project.clips(on: r.id)
        if let c = model.clip, c.trackId == r.id, !r.track.locked, !model.choosing {
            let a = x(c.start), b = max(a + 4, x(c.end)), inner = min(12, (b - a) / 3)
            if at.x > a - 30, at.x < a + inner { return .grip(c, .start) }
            if at.x > b - inner, at.x < b + 30 { return .grip(c, .end) }
            let y = at.y - TimelinePlan.ruler + state.lift
            if y > r.y + r.height / 2, let k = Keyframes.times(c).min(by: { abs(x(c.start + $0) - at.x) < abs(x(c.start + $1) - at.x) }), abs(x(c.start + k) - at.x) < 14 { return .key(c, k) }
        }
        if r.track.kind == .video {
            for (a, b) in zip(here, here.dropFirst()) where abs(x(b.start) - at.x) < 16 && a.duration * model.pps > 44 && b.duration * model.pps > 44 && b.start - a.end < 0.01 { return .joint(b) }
            let end = x(here.last?.end ?? 0)
            if at.x > end + 2, at.x < end + 60 { return .add }
        }
        if let c = here.last(where: { x($0.start) - 2 <= at.x && max(x($0.start) + 8, x($0.end)) >= at.x }) { return .clip(c) }
        return .lane
    }

    // MARK: taps and zoom

    @objc private func tapped(_ g: UITapGestureRecognizer) {
        let at = g.location(in: self)
        switch spot(at) {
        case .ruler:
            model.pause()
            model.seek(time(at.x))
        case .marker(let m):
            model.pause()
            model.seek(m.t)
            Haptic.pick()
        case .add: model.panel = .media
        case .joint(let c):
            Haptic.pick()
            model.select([c.id], reveal: true)
            model.panel = .transitions
        case .key(let c, let t):
            model.pause()
            model.seek(c.start + t)
        case .clip(let c), .grip(let c, _):
            if model.blade { return model.split(c.id, at: time(at.x)) }
            Haptic.pick()
            model.tap(c.id)
        case .lane: model.select([])
        }
    }

    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
        if g.state == .began {
            drop(cancelled: true)
            zoomFrom = model.pps
        }
        model.pps = TimeScale.clamp(zoomFrom * g.scale)
    }

    func gestureRecognizer(_ a: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith b: UIGestureRecognizer) -> Bool { a is UIPinchGestureRecognizer || b is UIPinchGestureRecognizer }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.phase == .began { down = touch.location(in: self) }
        return true
    }

    // MARK: dragging

    @objc private func dragged(_ g: UIPanGestureRecognizer) {
        let moved = g.translation(in: self)
        finger = g.location(in: self)
        switch g.state {
        case .began:
            model.pause()
            switch spot(down) {
            case .grip(let c, let side): take(c, side, at: finger.x - moved.x)
            case .key(let c, let t):
                grab = .key(c, t: t)
                model.beginGesture()
            default: grab = abs(moved.x) >= abs(moved.y) ? .scrub(from: model.time) : .rows(from: state.lift)
            }
        case .changed:
            switch grab {
            case .scrub(let t): model.seek(t - moved.x / model.pps)
            case .rows(let y): state.scroll(to: y - moved.y, plan)
            default: follow()
            }
        case .ended:
            if case .scrub = grab {
                speed = -g.velocity(in: self).x
                if abs(speed) > 60 { run() }
                grab = .none
            } else { drop() }
        default: drop(cancelled: true)
        }
    }

    @objc private func pressed(_ g: UILongPressGestureRecognizer) {
        finger = g.location(in: self)
        switch g.state {
        case .began:
            guard case .clip(let c) = spot(finger) else { return }
            if model.project.isLocked(c) {
                model.select([c.id])
                return
            }
            model.pause()
            if !model.selection.contains(c.id) { model.select([c.id]) }
            Haptic.tap()
            take(c, .move, at: finger.x)
        case .changed: if case .pull = grab { follow() }
        case .ended: drop()
        default: drop(cancelled: true)
        }
    }

    private func take(_ c: Clip, _ pull: EditorModel.Pull, at px: CGFloat) {
        model.beginGesture()
        let p = model.project
        // several picked clips move together and stay on their rows
        let others = pull == .move ? model.picked.filter { $0.id != c.id && !p.isLocked($0) } : []
        let edge = pull == .end ? c.end : c.start
        grab = .pull(c, pull, others, snaps: TimelineOps.snapPoints(p, except: Set([c.id] + others.map(\.id))), off: edge - time(px))
        if pull == .move { state.held = c.id }
        snapped = nil
        run()
    }

    /// the dragged thing goes where the finger is now
    private func follow() {
        switch grab {
        case .key(let c, let t):
            let want = (time(finger.x) - c.start).clamped(0...c.duration), head = c.inner(model.time)
            let to = model.snapping && abs(want - head) * model.pps < 6 ? head : want
            let base = model.gestureBase
            model.live { _ in TimelineOps.change(base, c.id) { $0 = Keyframes.move($0, from: t, to: TimeScale.round(to)) } }
        case .pull(let c, let pull, let others, let snaps, let off):
            let base = model.gestureBase, reach = 8 / model.pps, points = snaps + [model.time]
            let want = TimeScale.round(time(finger.x) + off)
            if pull == .move {
                var start = max(0, want), at: Double?
                var row = c.trackId
                if others.isEmpty, let over = self.row(at: finger.y), !over.track.locked, TimelineOps.takes(over.track.kind, c) { row = over.id }
                let ids = Set(others.map(\.id))
                if model.magnet, row == base.main.id {
                    let rest = base.clips(on: row).filter { $0.id != c.id && !ids.contains($0.id) }, t = time(finger.x)
                    slot = rest.count { ($0.start + $0.end) / 2 < t }
                    at = slot! < rest.count ? rest[slot!].start : rest.last?.end
                } else {
                    slot = nil
                    if let s = model.snap(start, points, reach: reach) { (start, at) = (s, s) } else if let e = model.snap(start + c.duration, points, reach: reach) { (start, at) = (max(0, e - c.duration), e) }
                }
                let by = max(start - c.start, -(others.map(\.start) + [c.start]).min()!)
                show(at)
                model.live { _ in
                    var n = base
                    for i in n.clips.indices where n.clips[i].id == c.id || ids.contains(n.clips[i].id) {
                        n.clips[i].start += by
                        if n.clips[i].id == c.id { n.clips[i].trackId = row }
                    }
                    return n
                }
            } else {
                let s = model.snap(want, points, reach: reach)
                show(s)
                model.live { _ in pull == .start ? TimelineOps.trimStart(base, c.id, to: s ?? want) : TimelineOps.trimEnd(base, c.id, to: s ?? want) }
            }
        default: break
        }
    }

    private func show(_ t: Double?) {
        if let t, t != snapped { Haptic.pick() }
        snapped = t
        state.guide = t
    }

    private func drop(cancelled: Bool = false) {
        switch grab {
        case .pull(let c, let pull, let others, _, _): if cancelled { model.cancelGesture() } else { model.settle([c.id] + others.map(\.id), pull, from: c.trackId, slot: slot) }
        case .key: if cancelled { model.cancelGesture() } else { model.endGesture() }
        default: break
        }
        grab = .none
        (state.held, state.guide, snapped, slot) = (nil, nil, nil, nil)
        state.scroll(to: state.lift, plan)
    }

    // MARK: rolling on, and pulling the timeline along at the edges

    private func run() {
        last = CACurrentMediaTime()
        guard link == nil else { return }
        let l = CADisplayLink(target: Beat(self), selector: #selector(Beat.beat))
        l.add(to: .main, forMode: .common)
        link = l
    }

    private final class Beat {
        weak var view: TimelineTouchView?
        init(_ v: TimelineTouchView) { view = v }
        @MainActor @objc func beat() { view?.beat() }
    }

    private func beat() {
        let now = CACurrentMediaTime(), dt = min(0.05, now - last)
        last = now
        if case .pull = grab {
            let edge = 46.0, w = bounds.width
            let push = finger.x < edge ? finger.x - edge : finger.x > w - edge ? finger.x - (w - edge) : 0
            // up and down too, when there are more rows than fit
            let lower = finger.y > bounds.height - 24 ? 1.0 : finger.y < TimelinePlan.ruler + 14 ? -1 : 0
            if lower != 0, state.held != nil { state.scroll(to: state.lift + lower * 160 * dt, plan) }
            if push != 0 {
                model.seek(model.time + push * 9 * dt / model.pps)
                follow()
            }
            return
        }
        guard abs(speed) > 24, !model.playing else {
            speed = 0
            return stop()
        }
        let was = model.time
        model.seek(was + speed * dt / model.pps)
        speed *= exp(-dt * 3.4)
        if model.time == was { speed = 0 }
    }
}
