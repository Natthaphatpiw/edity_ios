import Foundation

/// What animations, motion and transitions do to one clip at one moment. `blur` is px at 1080.
struct MoveState: Equatable {
    var alpha = 1.0, rot = 0.0, dx = 0.0, dy = 0.0, scale = 1.0, scaleX = 1.0, scaleY = 1.0, blur = 0.0
    var wipe = 1.0, split = 1.0, flash = 0.0, dark = 0.0
    // text only
    var reveal = 1.0, letterPop = 1.0, wordPop = 1.0, wave = 1.0, extraTracking = 0.0, glitch = 0.0

    init() {}

    init(_ c: Clip, at t: Double, _ W: Double, _ H: Double) {
        let lt = t - c.start
        if let a = c.animationIn, a.duration > 0 { animate(a.type, lt / a.duration, W, H, coming: true) }
        if let a = c.animationOut, a.duration > 0 { animate(a.type, (c.duration - lt) / a.duration, W, H, coming: false) }
        if let m = c.motion { move(m, lt, W, H) }
        if c.isMedia, let tr = c.transition, tr.duration > 0 { enter(tr.type, lt / tr.duration, W, H) }
    }

    mutating func animate(_ type: AnimationType, _ p: Double, _ W: Double, _ H: Double, coming: Bool) {
        guard type != .none, p < 1 else { return }
        let c = p.clamped(0...1)
        let e = Ease.out(c)
        let s = coming ? 1.0 : -1.0
        switch type {
        case .fade: alpha *= e
        case .pop:
            scale *= coming ? max(0.01, 0.3 + 0.7 * Ease.outBack(c)) : 0.5 + 0.5 * e
            alpha *= min(1, c * 3)
        case .letterPop: if coming { letterPop = c } else { alpha *= e }
        case .wordPop: if coming { wordPop = c } else { alpha *= e }
        case .wave: if coming { wave = c } else { alpha *= e }
        case .typewriter: if coming { reveal = c } else { alpha *= e }
        case .trackingIn:
            extraTracking += (1 - e) * (coming ? 34 : 18)
            alpha *= coming ? min(1, e * 1.25) : e
        case .slideUp:
            dy += (1 - e) * 0.12 * H * s
            alpha *= e
        case .slideDown:
            dy -= (1 - e) * 0.12 * H * s
            alpha *= e
        case .slideLeft:
            dx += (1 - e) * 0.25 * W * s
            alpha *= e
        case .slideRight:
            dx -= (1 - e) * 0.25 * W * s
            alpha *= e
        case .zoomIn:
            scale *= 0.6 + 0.4 * e
            alpha *= e
        case .zoomOut:
            scale *= 1.4 - 0.4 * e
            alpha *= e
        case .bounce:
            scale *= 1 + sin(p * .pi * 2.5) * (1 - p) * 0.3
            alpha *= min(1, p * 4)
        case .wipe: wipe = e
        case .splitIn:
            split = e
            alpha *= min(1, e * 1.4)
        case .swing:
            if coming {
                rot += -22 * cos(c * .pi * 2.6) * pow(1 - c, 1.6)
                scale *= 0.86 + 0.14 * e
                alpha *= min(1, c * 4)
            } else {
                rot += 14 * (1 - e)
                alpha *= e
            }
        case .drop:
            if coming {
                dy -= (1 - Ease.outBounce(c)) * 0.16 * H
                alpha *= min(1, c * 5)
            } else {
                dy += (1 - e) * 0.08 * H
                alpha *= e
            }
        case .blurIn:
            blur += (1 - e) * 22
            alpha *= min(1, e * 1.4)
            if coming { scale *= 1.08 - 0.08 * e }
        case .riseBlur:
            dy += (1 - e) * 0.065 * H * s
            blur += (1 - e) * 14
            alpha *= min(1, e * 1.3)
        case .elastic:
            scale *= coming ? max(0.05, 0.2 + 0.8 * Ease.elastic(c)) : 0.4 + 0.6 * e
            alpha *= min(1, c * 4)
        case .stamp:
            if coming {
                let hit = Ease.out(min(1, c / 0.55))
                let recoil = c > 0.55 ? sin((c - 0.55) / 0.45 * .pi) * 0.08 : 0
                scale *= 2.15 - 1.15 * hit - recoil
                alpha *= min(1, c * 5)
                blur += (1 - hit) * 10
            } else {
                scale *= 1 + (1 - e) * 0.5
                alpha *= e
            }
        case .scaleBounce:
            if coming {
                let squash = sin(c * .pi * 2) * (1 - c) * 0.16
                scale *= max(0.05, 0.2 + 0.8 * Ease.outBounce(c))
                scaleX *= 1 + squash
                scaleY *= 1 - squash * 0.7
                alpha *= min(1, c * 4)
            } else {
                scale *= 0.4 + 0.6 * e
                alpha *= e
            }
        case .flipIn:
            scaleY *= max(0.02, e)
            dy += (1 - e) * 0.03 * H * s
            alpha *= min(1, c * 2.4)
        case .glitchIn:
            if coming {
                glitch = 1 - c
                dx += sin(c * 48) * (1 - c) * 0.022 * W
                dy += cos(c * 37) * (1 - c) * 0.008 * H
                alpha *= c < 0.12 ? 0.35 : c < 0.22 ? 1 : c < 0.3 ? 0.55 : 1
            } else {
                dx += sin(c * 36) * (1 - c) * 0.018 * W
                alpha *= e
            }
        case .shakeIn:
            dx += sin(c * .pi * 5) * (1 - c) * 0.026 * W
            rot += sin(c * .pi * 5) * (1 - c) * 4.5
            alpha *= min(1, c * 4.5)
        default: break
        }
    }

    /// Runs as long as the clip is on screen. Doubles on purpose: 32-bit numbers give other jumps in `jitter`.
    mutating func move(_ m: LoopMotion, _ lt: Double, _ W: Double, _ H: Double) {
        guard m.type != .none, m.amount > 0 else { return }
        let a = min(1, m.amount), t = max(0, lt), cycles = max(0.02, m.speed)
        let ph = 2 * .pi * cycles * t
        let ramp = min(1, lt / 0.4)
        switch m.type {
        case .float: dy += sin(ph) * a * 0.014 * H * ramp
        case .sway: rot += sin(ph) * a * 9 * ramp
        case .pulse: scale *= 1 + a * 0.07 * (0.5 - 0.5 * cos(ph)) * ramp
        case .heartbeat:
            let c = Ease.fract(cycles * t)
            let one = c < 0.18 ? sin(c / 0.18 * .pi) : 0
            let two = c >= 0.24 && c < 0.42 ? sin((c - 0.24) / 0.18 * .pi) * 0.72 : 0
            scale *= 1 + a * 0.11 * max(one, two) * ramp
        case .wiggle:
            rot += sin(ph) * a * 6 * ramp
            dx += sin(ph * 1.37 + 1) * a * 0.005 * W * ramp
        case .jitter:
            let n = (t * max(1, m.speed * 2)).rounded(.down)
            func r(_ k: Double, _ o: Double) -> Double { Ease.fract(sin(n * k + o) * 43758.5453) * 2 - 1 }
            dx += r(12.9898, 0) * a * 0.004 * W * ramp
            dy += r(78.233, 1.7) * a * 0.004 * H * ramp
            rot += r(39.425, 3.1) * a * 2.8 * ramp
        case .spin: rot += (360 * cycles * t * max(0.3, a)).truncatingRemainder(dividingBy: 360)
        default: break
        }
    }

    /// belongs to the clip that comes in; the one before it is already gone
    mutating func enter(_ type: TransitionType, _ p: Double, _ W: Double, _ H: Double) {
        guard type != .none, p >= 0, p < 1 else { return }
        let e = Ease.inOut(p), o = Ease.out(p)
        switch type {
        case .fade: alpha *= e
        case .dipBlack: dark = max(dark, 1 - e)
        case .flash: flash = max(flash, pow(1 - p, 2))
        case .zoom:
            scale *= 1 + 0.35 * (1 - o)
            blur += (1 - p) * 14
        case .slideLeft: dx += (1 - o) * W
        case .slideUp: dy += (1 - o) * H
        case .whip:
            dx += (1 - o) * W * 0.5
            blur += (1 - p) * 26
        case .blur: blur += (1 - p) * 30
        default: break
        }
    }
}

extension ZoomKey {
    static func at(_ keys: [ZoomKey]?, _ lt: Double) -> ZoomKey? {
        guard let ks = keys?.sorted(by: { $0.t < $1.t }), let first = ks.first, let last = ks.last else { return nil }
        if lt <= first.t { return first }
        if lt >= last.t { return last }
        for (a, b) in zip(ks, ks.dropFirst()) where lt >= a.t && lt <= b.t {
            let p = Ease.inOut((lt - a.t) / max(1e-3, b.t - a.t))
            return ZoomKey(t: lt, scale: a.scale + (b.scale - a.scale) * p, x: a.x + (b.x - a.x) * p, y: a.y + (b.y - a.y) * p)
        }
        return last
    }
}
