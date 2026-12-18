import Foundation

/// The three numbers of a channel's profile.
enum ChannelMetric: String, CaseIterable, Identifiable {
    case followers, likes, videos
    var id: String { rawValue }
    var title: String { switch self { case .followers: "ผู้ติดตาม"; case .likes: "ถูกใจทั้งหมด"; case .videos: "จำนวนคลิป" } }
    var unit: String { switch self { case .followers: "คน"; case .likes: "ครั้ง"; case .videos: "คลิป" } }
    func of(_ d: ChannelDay) -> Double? { switch self { case .followers: d.followers; case .likes: d.likes; case .videos: d.videos } }
}

struct ChannelPoint: Equatable, Identifiable {
    let day: String, value: Double
    var id: String { day }
    /// the middle of the day, so that a day stands at the same place in every time zone
    var date: Date { (Fmt.date(day) ?? .now).addingTimeInterval(12 * 3600) }
}

/// What the page reads out of the days and clips. Only days that were really given count: nothing is filled in between them.
enum ChannelNumbers {
    /// the day the server writes today's numbers under, wherever the phone is
    static func today(_ now: Date = .now) -> String {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Bangkok") ?? .current
        let d = c.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d-%02d-%02d", d.year!, d.month!, d.day!)
    }

    static func series(_ days: [ChannelDay], _ m: ChannelMetric) -> [ChannelPoint] { days.compactMap { d in m.of(d).map { ChannelPoint(day: d.day, value: $0) } } }

    /// the newest number against the oldest one of the 30 days before it: "เพิ่ม 320 ใน 28 วัน"
    static func change(_ points: [ChannelPoint]) -> (text: String, up: Bool)? {
        guard let last = points.last, let first = points.first(where: { Day.between($0.day, last.day) <= 30 }), first != last else { return nil }
        let d = last.value - first.value, days = Day.between(first.day, last.day)
        return ("\(d == 0 ? "เท่าเดิม" : "\(d > 0 ? "เพิ่ม" : "ลด") \(Fmt.number(abs(d)))") ใน \(days) วัน", d > 0)
    }

    /// Round numbers around the line. Not from zero: a channel of 12,000 that grew by 80 would look flat.
    static func ticks(_ values: [Double]) -> [Double] {
        guard let lo = values.min(), let hi = values.max() else { return [0, 1, 2] }
        let span = hi > lo ? hi - lo : max(2, (hi * 0.1).rounded()), raw = span / 3, p = pow(10, floor(log10(raw)))
        let step = max(1, [1, 2, 5, 10].map { $0 * p }.first { $0 >= raw } ?? 10 * p)
        var out = [max(0, floor((hi == lo ? lo - step : lo) / step) * step)]
        while out[out.count - 1] < hi || out.count < 3 { out.append(out[out.count - 1] + step) }
        return out
    }
    static func tick(_ v: Double, of ticks: [Double]) -> String { let hi = ticks.last ?? 0; return hi - (ticks.first ?? 0) < 1000 && hi >= 1000 ? Fmt.number(v) : Fmt.count(v) }

    /// The days with a name under the line: the last one, then every one before it whose name has room. The names at both ends stay within the line.
    static func named(_ points: [ChannelPoint], width: CGFloat, room: CGFloat = 60, gap: CGFloat = 6) -> [ChannelPoint] {
        guard let first = points.first, let last = points.last, width > 0 else { return [] }
        let all = last.date.timeIntervalSince(first.date)
        var out: [ChannelPoint] = [], edge = CGFloat.infinity
        for p in points.reversed() {
            let x = all > 0 ? p.date.timeIntervalSince(first.date) / all * width : width, left = p == last ? width - room : p == first ? 0 : x - room / 2
            if left + room <= edge - gap { out.append(p); edge = left }
        }
        return out.reversed()
    }

    enum Order: String, CaseIterable { case new, views, engagement; var title: String { switch self { case .new: "ล่าสุด"; case .views: "ยอดดู"; case .engagement: "การมีส่วนร่วม" } } }
    /// the server's order is newest first; equal ones keep it
    static func sorted(_ clips: [ChannelClip], _ by: Order) -> [ChannelClip] {
        func key(_ c: ChannelClip) -> Double { by == .views ? c.views : c.engagementPct ?? 0 }
        return by == .new ? clips : clips.enumerated().sorted { (key($0.element), -$0.offset) > (key($1.element), -$1.offset) }.map(\.element)
    }
    /// said once there are two clips to take the middle of
    static func average(_ clips: [ChannelClip]) -> String? {
        let seen = clips.filter { $0.views > 0 }
        guard seen.count > 1 else { return nil }
        let views = seen.reduce(0) { $0 + $1.views }, reacted = seen.reduce(0) { $0 + $1.likes + $1.comments + $1.shares }
        return "ยอดดูเฉลี่ย \(Fmt.count((views / Double(seen.count)).rounded())) มีส่วนร่วม \(String(format: "%.1f", reacted / views * 100))%"
    }
}
