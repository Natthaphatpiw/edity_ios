import Foundation

/// A smooth line through a few points, input level to output level. It never overshoots between two points (Fritsch and Carlson).
enum ToneCurveMath {
    static let straight = [CurvePoint(x: 0, y: 0), CurvePoint(x: 1, y: 1)]

    static func tidy(_ points: [CurvePoint]?) -> [CurvePoint] {
        let src = (points?.count ?? 0) >= 2 ? points! : straight
        var out: [CurvePoint] = []
        for p in src.sorted(by: { $0.x < $1.x }) {
            let q = CurvePoint(x: p.x.clamped(0...1), y: p.y.clamped(0...1))
            if let last = out.last, q.x - last.x < 0.004 { continue }
            out.append(q)
        }
        return out.count >= 2 ? out : straight
    }

    static func isStraight(_ points: [CurvePoint]?) -> Bool {
        guard let points, points.count >= 2 else { return true }
        return points.allSatisfy { abs($0.x - $0.y) < 0.004 }
    }

    static func line(_ points: [CurvePoint]?) -> (Double) -> Double {
        let p = tidy(points), n = p.count
        let dx = (0..<n - 1).map { p[$0 + 1].x - p[$0].x }
        let slope = (0..<n - 1).map { (p[$0 + 1].y - p[$0].y) / dx[$0] }
        var m = [Double](repeating: 0, count: n)
        m[0] = slope[0]
        m[n - 1] = slope[n - 2]
        for i in 1..<max(1, n - 1) { m[i] = slope[i - 1] * slope[i] <= 0 ? 0 : (slope[i - 1] + slope[i]) / 2 }
        for i in 0..<n - 1 {
            if slope[i] == 0 {
                m[i] = 0
                m[i + 1] = 0
                continue
            }
            let a = m[i] / slope[i], b = m[i + 1] / slope[i], s = a * a + b * b
            if s > 9 {
                let t = 3 / s.squareRoot()
                m[i] = t * a * slope[i]
                m[i + 1] = t * b * slope[i]
            }
        }
        return { x in
            if x <= p[0].x { return p[0].y }
            if x >= p[n - 1].x { return p[n - 1].y }
            var i = 0
            while i < n - 2, x > p[i + 1].x { i += 1 }
            let h = dx[i], t = (x - p[i].x) / h, t2 = t * t, t3 = t2 * t
            let y = (2 * t3 - 3 * t2 + 1) * p[i].y + (t3 - 2 * t2 + t) * h * m[i] + (-2 * t3 + 3 * t2) * p[i + 1].y + (t3 - t2) * h * m[i + 1]
            return y.clamped(0...1)
        }
    }

    /// 256 output levels, one per input level
    static func table(_ points: [CurvePoint]?) -> [UInt8] {
        let f = line(points)
        return (0..<256).map { UInt8((f(Double($0) / 255) * 255).rounded()) }
    }
}
