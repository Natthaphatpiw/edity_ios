import Foundation

/// Money, counts, dates and lengths the way the website writes them.
enum Fmt {
    private static let grouped: NumberFormatter = { let f = NumberFormatter(); f.locale = Locale(identifier: "en_US"); f.numberStyle = .decimal; f.maximumFractionDigits = 0; return f }()

    static func number(_ n: Double) -> String { grouped.string(from: n.rounded() as NSNumber) ?? String(Int(n.rounded())) }
    static func baht(_ n: Double) -> String { "฿" + number(n) }
    /// "฿2,000" or "฿3,500–6,000"
    static func baht(_ a: Double, _ b: Double) -> String { a == b ? baht(b) : "\(baht(a))–\(number(b))" }

    /// 182000 → "182K", 1200000 → "1.2M"
    static func count(_ n: Double) -> String {
        func short(_ v: Double, _ digits: Int, _ unit: String) -> String { var s = String(format: "%.\(digits)f", v); if s.hasSuffix(".0") { s.removeLast(2) }; return s + unit }
        if n >= 1_000_000 { return short(n / 1_000_000, n >= 10_000_000 ? 0 : 1, "M") }
        if n >= 1_000 { return short(n / 1_000, n >= 100_000 ? 0 : 1, "K") }
        return String(Int(n))
    }

    private static let months = ["ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.", "ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค."]
    static let monthsLong = ["มกราคม", "กุมภาพันธ์", "มีนาคม", "เมษายน", "พฤษภาคม", "มิถุนายน", "กรกฎาคม", "สิงหาคม", "กันยายน", "ตุลาคม", "พฤศจิกายน", "ธันวาคม"]
    static let calendar: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "th_TH"); c.firstWeekday = 1; return c }()

    private static let withFraction: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()
    private static let plain: ISO8601DateFormatter = ISO8601DateFormatter()

    /// "2026-12-15T15:25:44.101Z", or a plain day "2026-12-15" (Thai local day)
    static func date(_ s: String?) -> Date? {
        guard let s, !s.isEmpty else { return nil }
        if s.count == 10 {
            let p = s.split(separator: "-").compactMap { Int($0) }
            return p.count == 3 ? calendar.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) : nil
        }
        return withFraction.date(from: s) ?? plain.date(from: s)
    }

    /// today and any day as the server writes it
    static func day(_ d: Date = .now) -> String { let c = calendar.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!) }

    /// "9 ธ.ค.", with the Buddhist year when it is not this year
    static func thai(_ s: String?, time: Bool = false) -> String { date(s).map { thai($0, time: time) } ?? "" }
    static func thai(_ d: Date, time: Bool = false) -> String {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: d)
        var s = "\(c.day!) \(months[c.month! - 1])"
        if c.year != calendar.component(.year, from: .now) { s += " \(c.year! + 543)" }
        if time { s += String(format: " %02d:%02d", c.hour!, c.minute!) }
        return s
    }

    /// "เมื่อสักครู่", "4 ชม. ที่แล้ว", "เมื่อวาน", and the day itself after a week
    static func ago(_ s: String?, now: Date = .now) -> String {
        guard let d = date(s) else { return "" }
        let min = Int(now.timeIntervalSince(d) / 60)
        if min < 1 { return "เมื่อสักครู่" }
        if min < 60 { return "\(min) นาทีที่แล้ว" }
        if min < 24 * 60 { return "\(min / 60) ชม. ที่แล้ว" }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: d), to: calendar.startOfDay(for: now)).day ?? 0
        return days <= 1 ? "เมื่อวาน" : days < 7 ? "\(days) วันที่แล้ว" : thai(d)
    }

    /// "อีก 2 วัน 4 ชม."
    static func left(_ s: String?, now: Date = .now) -> String {
        guard let d = date(s) else { return "" }
        let t = d.timeIntervalSince(now)
        if t <= 0 { return "ครบกำหนดแล้ว" }
        let h = Int(t / 3600)
        if h >= 24 { return "อีก \(h / 24) วัน" + (h % 24 > 0 ? " \(h % 24) ชม." : "") }
        return h >= 1 ? "อีก \(h) ชม." : "อีก \(max(1, Int(t / 60))) นาที"
    }

    /// "0:07", "12:40"
    static func clock(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }

    /// "1.2 GB" / "340 MB"
    static func bytes(_ b: Double) -> String {
        let gb = b / 1_073_741_824
        if gb >= 1 { var s = String(format: gb >= 10 ? "%.0f" : "%.1f", gb); if s.hasSuffix(".0") { s.removeLast(2) }; return s + " GB" }
        return b >= 1_048_576 ? "\(Int((b / 1_048_576).rounded())) MB" : "\(max(1, Int((b / 1024).rounded()))) KB"
    }
}

extension String {
    /// The length as the website and the server count it: a Thai vowel or tone mark over a letter is one more, so a text that
    /// looks 1,500 long is nearer 2,000. A limit or a minimum counted in any other way would let the server cut the end off.
    var length: Int { utf16.count }
    /// at most that long, and no letter cut in half
    func cut(_ n: Int) -> String {
        guard length > n else { return self }
        return String(self[..<rangeOfComposedCharacterSequence(at: utf16.index(startIndex, offsetBy: n)).lowerBound])
    }
}
