import Foundation

enum Ease {
    static func out(_ p: Double) -> Double { 1 - pow(1 - p, 3) }
    static func inOut(_ p: Double) -> Double { p < 0.5 ? 4 * p * p * p : 1 - pow(-2 * p + 2, 3) / 2 }
    static func outBack(_ p: Double) -> Double { 1 + 2.70158 * pow(p - 1, 3) + 1.70158 * pow(p - 1, 2) }

    static func outBounce(_ p: Double) -> Double {
        let n = 7.5625, d = 2.75
        if p < 1 / d { return n * p * p }
        if p < 2 / d { return n * pow(p - 1.5 / d, 2) + 0.75 }
        if p < 2.5 / d { return n * pow(p - 2.25 / d, 2) + 0.9375 }
        return n * pow(p - 2.625 / d, 2) + 0.984375
    }

    static func elastic(_ p: Double) -> Double {
        p <= 0 ? 0 : p >= 1 ? 1 : pow(2, -9 * p) * sin((10 * p - 0.75) * 2 * .pi / 3) + 1
    }

    static func fract(_ v: Double) -> Double { v - v.rounded(.down) }
    /// -1...1, the same jumps for the same number
    static func noise(_ x: Double) -> Double { 2 * fract(sin(127.1 * x) * 43758.5453) - 1 }
}

/// The graphs a keyed value can follow from one key to the next (EDITOR_FORMAT.md 2.4). 0 gives 0 and 1 gives 1; back, bounce and elastic leave 0...1 on the way.
extension Ease {
    private static let b1 = 1.70158, b2 = 1.70158 * 1.525, b3 = 2.70158

    /// A name this app does not know is a straight line, and so is `custom` without a curve that can be read: the website draws those the same way.
    static func named(_ e: KeyEase?, curve: [Double]? = nil, _ p: Double) -> Double {
        switch e?.rawValue {
        case "in": p * p * p
        case "out": out(p)
        case "in-out": inOut(p)
        case "sine-in": 1 - cos(p * .pi / 2)
        case "sine-out": sin(p * .pi / 2)
        case "sine-in-out": -(cos(.pi * p) - 1) / 2
        case "quad-in": p * p
        case "quad-out": 1 - (1 - p) * (1 - p)
        case "quad-in-out": p < 0.5 ? 2 * p * p : 1 - pow(-2 * p + 2, 2) / 2
        case "expo-in": p <= 0 ? 0 : pow(2, 10 * p - 10)
        case "expo-out": p >= 1 ? 1 : 1 - pow(2, -10 * p)
        case "expo-in-out": p <= 0 ? 0 : p >= 1 ? 1 : p < 0.5 ? pow(2, 20 * p - 10) / 2 : (2 - pow(2, -20 * p + 10)) / 2
        case "back-in": b3 * p * p * p - b1 * p * p
        case "back-out": outBack(p)
        case "back-in-out": p < 0.5 ? pow(2 * p, 2) * ((b2 + 1) * 2 * p - b2) / 2 : (pow(2 * p - 2, 2) * ((b2 + 1) * (p * 2 - 2) + b2) + 2) / 2
        case "bounce-out": outBounce(p)
        case "elastic-out": p <= 0 ? 0 : p >= 1 ? 1 : pow(2, -10 * p) * sin((p * 10 - 0.75) * 2 * .pi / 3) + 1
        case "custom": curve.flatMap { bezier($0, p) } ?? p
        default: p
        }
    }

    /// y of a CSS-style cubic bezier `[x1, y1, x2, y2]` at x; nil when the curve is not four finite numbers
    static func bezier(_ c: [Double], _ x: Double) -> Double? {
        guard c.count == 4, c.allSatisfy(\.isFinite) else { return nil }
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        let x1 = c[0].clamped(0...1), x2 = c[2].clamped(0...1)
        func at(_ a: Double, _ b: Double, _ t: Double) -> Double { 3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t }
        // x(t) never goes backwards while x1 and x2 stay inside 0...1, so halving finds the one t
        var lo = 0.0, hi = 1.0, t = x
        for _ in 0..<24 {
            let v = at(x1, x2, t)
            if abs(v - x) < 1e-6 { break }
            if v < x { lo = t } else { hi = t }
            t = (lo + hi) / 2
        }
        return at(c[1], c[3], t)
    }

    /// a curve that is safe to store: x inside 0...1, y inside -1...2, three decimals
    static func clean(_ c: [Double]?) -> [Double]? {
        guard let c, c.count == 4, c.allSatisfy(\.isFinite) else { return nil }
        func r(_ v: Double) -> Double { (v * 1000).rounded() / 1000 }
        return [r(c[0].clamped(0...1)), r(c[1].clamped(-1...2)), r(c[2].clamped(0...1)), r(c[3].clamped(-1...2))]
    }
}
