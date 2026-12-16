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
