import Foundation

/// The timeline's zoom, from a whole long clip on one screen down to a microsecond a tick, and the clock that follows it.
enum TimeScale {
    static let smallest = 1e-6
    static let range: ClosedRange<Double> = 1...1.3e8
    private static let coarse: [Double] = [1, 2, 5, 10, 15, 30, 60, 120, 300, 600, 1800]
    private static let steps: [Double] = (-6 ... -1).flatMap { e in [1.0, 2, 5].map { Double("\(Int($0))e\(e)")! } } + coarse

    struct Tick: Equatable {
        /// seconds between two labels
        var step: Double
        /// marks between two labels
        var minor: Int
        var decimals: Int
    }

    static func decimals(_ step: Double) -> Int { step >= 1 ? 0 : min(6, Int((-log10(step) - 1e-9).rounded(.up))) }
    private static func room(_ decimals: Int) -> Double { 62 + (decimals > 0 ? 6 + Double(decimals) * 7.5 : 0) }

    static func tick(_ pps: Double) -> Tick {
        let step = steps.first { $0 * pps >= room(decimals($0)) } ?? steps.last!
        let lead = step >= 1 ? step : (step / pow(10, floor(log10(step) + 1e-9))).rounded()
        var minor = step >= 10 ? [10: 5, 15: 3, 30: 3, 60: 6, 120: 4, 300: 5, 600: 5, 1800: 6][step] ?? 5 : lead == 2 ? 4 : 5
        if step / Double(minor) < smallest * 0.99 { minor = 1 }
        return Tick(step: step, minor: minor, decimals: decimals(step))
    }

    /// the zoom at which one label stands for `step` seconds
    static func pps(for step: Double) -> Double { clamp(room(decimals(step)) / step * 1.08) }

    static func clamp(_ pps: Double) -> Double { pps.clamped(range) }

    /// times set by hand sit on whole microseconds
    static func round(_ t: Double) -> Double { (t * 1e6).rounded() / 1e6 }

    /// 00:04, 00:04.25, 00:04.123456. Digits are cut, not rounded: the clock never shows a moment still ahead.
    static func clock(_ t: Double, _ decimals: Int = 0) -> String {
        let unit = pow(10, Double(decimals))
        let ticks = Int((max(0, t.isFinite ? t : 0) * unit + 1e-4).rounded(.down))
        let whole = ticks / Int(unit)
        let base = String(format: "%02d:%02d", whole / 60, whole % 60)
        return decimals > 0 ? base + "." + String(format: "%0\(decimals)d", ticks % Int(unit)) : base
    }

    /// "4", "4.25", "1:02.5", "00:01:02.123456"; nil when it is not a time
    static func parse(_ text: String) -> Double? {
        let parts = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".").split(separator: ":", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        var sum = 0.0
        for p in parts {
            guard !p.isEmpty, p != ".", p.allSatisfy({ ("0"..."9").contains($0) || $0 == "." }), p.filter({ $0 == "." }).count <= 1, let v = Double(p.hasPrefix(".") ? "0" + p : String(p)) else { return nil }
            sum = sum * 60 + v
        }
        return round(sum)
    }

    static func label(_ step: Double) -> String {
        step >= 60 ? "\(Int(step / 60)) นาที" : step >= 1 ? "\(Int(step)) วิ" : String(format: "%.\(decimals(step))f วิ", step)
    }
}
