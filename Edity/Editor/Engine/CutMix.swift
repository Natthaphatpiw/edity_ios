import CoreGraphics
import Foundation

/// Where one picture clip ends exactly where the next one on its row starts. A transition belongs to the clip that comes in; the clip going out stays on
/// screen while it runs, its footage simply going on (EDITOR_FORMAT.md 2.6). Nothing on the timeline moves or gets shorter.
struct Cuts {
    /// two clips meet when one ends within this many seconds of the other's start
    static let near = 1e-3

    /// incoming clip id -> the clip going out
    private(set) var out: [String: Clip] = [:]
    /// outgoing clip id -> the moment it finally leaves the screen
    private(set) var tails: [String: Double] = [:]

    init(_ p: Project) {
        for row in Dictionary(grouping: p.clips.filter(\.isMedia), by: \.trackId).values {
            let row = row.sorted { $0.start < $1.start }
            for (a, b) in zip(row, row.dropFirst()) where abs(a.end - b.start) <= Self.near {
                out[b.id] = a
                let span = Self.span(b)
                if span > 0 { tails[a.id] = b.start + span }
            }
        }
    }

    /// how long the transition into a clip is on screen: its length, but never past the clip itself
    static func span(_ b: Clip) -> Double {
        guard b.isMedia, let tr = b.transition, tr.type != .none, tr.duration > 0 else { return 0 }
        return min(tr.duration, b.duration)
    }

    /// The transition `c` is inside at `t`, as progress 0..<1. A type this app does not know is a straight cut.
    static func progress(_ c: Clip, at t: Double) -> Double? {
        guard c.isMedia, let tr = c.transition, tr.duration > 0, CutMix.types.contains(tr.type), t >= c.start, t - c.start < tr.duration else { return nil }
        return (t - c.start) / tr.duration
    }

    /// when a clip finally leaves the screen: its end, or the end of the transition into the clip after it
    func shownUntil(_ c: Clip) -> Double { tails[c.id] ?? c.end }
}

/// How the two full-frame layers of a cut are put down at one moment: A is the clip going out, B the one coming in.
enum CutMix {
    static let types: Set<TransitionType> = [.fade, .blur, .dipBlack, .dipWhite, .slideLeft, .slideRight, .slideUp, .slideDown, .whip, .zoom, .zoomOut, .spin, .wipeLeft, .wipeRight, .wipeUp, .wipeDown, .circle, .flash, .shake]

    /// `blur` is px at 1080; scaling and turning happen around the pivot
    struct Place: Equatable {
        var alpha = 1.0, dx = 0.0, dy = 0.0, scale = 1.0, rot = 0.0, blur = 0.0
    }

    enum Reveal: Equatable {
        case rect(CGRect)
        case circle(CGPoint, Double)
    }

    enum Step: Equatable {
        /// a layer; with `only`, just the part of it inside that shape of the frame
        case a(Place)
        case b(Place, only: Reveal? = nil)
        /// the whole frame in black or white
        case fill(white: Bool, alpha: Double)
    }

    /// In the order they are drawn. `hasA` false: nothing goes out (the first clip of a row, a gap before it, or its picture is not there), and the clip comes in over what is drawn already.
    static func steps(_ type: TransitionType, _ p: Double, hasA: Bool, _ W: Double, _ H: Double, pivot: CGPoint) -> [Step] {
        let e = Ease.inOut(p), o = Ease.out(p), i = p * p * p, h = sin(.pi * p.clamped(0...1))
        func both(_ a: Place, _ b: Place) -> [Step] { hasA ? [.a(a), .b(b)] : [.b(b)] }
        func reveal(_ shape: Reveal) -> [Step] { hasA ? [.a(Place()), .b(Place(), only: shape)] : [.b(Place(), only: shape)] }
        func dip(_ q: Double, half: Double, white: Bool, _ down: (Double) -> Double, _ up: (Double) -> Double) -> [Step] {
            q < half ? (hasA ? [.a(Place())] : []) + [.fill(white: white, alpha: down(q))] : [.b(Place()), .fill(white: white, alpha: up(q))]
        }
        switch type {
        case .fade: return both(Place(), Place(alpha: e))
        case .dipBlack, .dipWhite:
            // with nothing going out there is no first half: the clip rises out of the colour
            return dip(hasA ? p : 0.5 + p / 2, half: 0.5, white: type == .dipWhite, { Ease.inOut($0 * 2) }, { 1 - Ease.inOut(($0 - 0.5) * 2) })
        case .flash:
            return dip(hasA ? p : 0.3 + 0.7 * p, half: 0.3, white: true, { pow($0 / 0.3, 2) }, { pow(1 - ($0 - 0.3) / 0.7, 2) })
        case .slideLeft: return both(Place(dx: -o * W), Place(dx: (1 - o) * W))
        case .slideRight: return both(Place(dx: o * W), Place(dx: -(1 - o) * W))
        case .slideUp: return both(Place(dy: -o * H), Place(dy: (1 - o) * H))
        case .slideDown: return both(Place(dy: o * H), Place(dy: -(1 - o) * H))
        case .whip:
            return hasA ? [.a(Place(dx: -e * W, blur: 26 * h)), .b(Place(dx: (1 - e) * W, blur: 26 * h))] : [.b(Place(dx: (1 - o) * W * 0.5, blur: 26 * (1 - p)))]
        case .zoom:
            return hasA ? [.a(Place(scale: 1 + 1.2 * i, blur: 14 * h)), .b(Place(alpha: (p - 0.1) / 0.4, scale: 0.5 + 0.5 * o, blur: 14 * h))] : [.b(Place(scale: 1 + 0.35 * (1 - o), blur: 14 * (1 - p)))]
        case .zoomOut:
            return hasA ? [.b(Place(scale: 1 + 1.2 * (1 - o), blur: 14 * h)), .a(Place(alpha: 1 - (p - 0.45) / 0.4, scale: 1 - 0.5 * i, blur: 14 * h))] : [.b(Place(alpha: e, scale: 0.7 + 0.3 * o))]
        case .spin:
            return both(Place(scale: 1 + 0.8 * i, rot: 90 * i, blur: 12 * h), Place(alpha: hasA ? (p - 0.2) / 0.4 : e, scale: 1 + 0.8 * (1 - o), rot: -90 * (1 - o), blur: 12 * h))
        case .blur: return both(Place(blur: 30 * p), Place(alpha: hasA ? e : 1, blur: 30 * (1 - p)))
        case .wipeRight: return reveal(.rect(CGRect(x: 0, y: 0, width: W * e, height: H)))
        case .wipeLeft: return reveal(.rect(CGRect(x: W * (1 - e), y: 0, width: W * e, height: H)))
        case .wipeDown: return reveal(.rect(CGRect(x: 0, y: 0, width: W, height: H * e)))
        case .wipeUp: return reveal(.rect(CGRect(x: 0, y: H * (1 - e), width: W, height: H * e)))
        case .circle:
            let far = hypot(max(pivot.x, W - pivot.x), max(pivot.y, H - pivot.y))
            return reveal(.circle(pivot, max(0.5, e * far)))
        case .shake:
            let place = Place(dx: sin(p * 38) * 0.035 * W * h, dy: cos(p * 31) * 0.02 * H * h, scale: 1 + 0.08 * h, blur: 10 * h)
            return [hasA && p < 0.5 ? .a(place) : .b(place)]
        default: return [.b(Place())]
        }
    }
}
