import Foundation

/// Days as the text the creator typed, "2026-12-15", never moved by a time zone.
enum Day {
    static let weekdays = ["อา", "จ", "อ", "พ", "พฤ", "ศ", "ส"]
    private static let weekdaysLong = ["อาทิตย์", "จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์"]

    static var today: String { Fmt.day() }
    static func date(_ s: String) -> Date { Fmt.date(s) ?? .now }
    static func add(_ s: String, _ n: Int) -> String { Fmt.day(Fmt.calendar.date(byAdding: .day, value: n, to: date(s)) ?? date(s)) }
    /// whole days from `a` to `b`, positive when b is later
    static func between(_ a: String, _ b: String) -> Int { Fmt.calendar.dateComponents([.day], from: date(a), to: date(b)).day ?? 0 }
    static func month(_ s: String) -> String { String(s.prefix(7)) }
    static func shift(_ month: String, _ n: Int) -> String { Fmt.calendar.date(byAdding: .month, value: n, to: date(month + "-01")).map { self.month(Fmt.day($0)) } ?? month }
    static func weekday(_ s: String) -> Int { Fmt.calendar.component(.weekday, from: date(s)) - 1 }

    /// "ธันวาคม 2569"
    static func monthName(_ key: String) -> String { let p = key.split(separator: "-").compactMap { Int($0) }; return p.count == 2 ? "\(Fmt.monthsLong[p[1] - 1]) \(p[0] + 543)" : key }
    /// "วันนี้", "พรุ่งนี้", "ศ. 18 ธ.ค."
    static func heading(_ s: String) -> String {
        switch between(today, s) { case 0: "วันนี้"; case 1: "พรุ่งนี้"; default: "\(weekdays[weekday(s)]). \(Fmt.thai(s))" }
    }
    static func long(_ s: String) -> String { "วัน\(weekdaysLong[weekday(s)])ที่ \(Fmt.thai(s))" }

    /// the weeks a month's grid shows, Sunday first; days outside the month fill the first and last week
    static func grid(_ key: String) -> [[String]] {
        let start = add(key + "-01", -weekday(key + "-01"))
        var weeks: [[String]] = []
        for w in 0..<6 {
            let week = (0..<7).map { add(start, w * 7 + $0) }
            if w > 3, month(week[0]) != key { break }
            weeks.append(week)
        }
        return weeks
    }
}
