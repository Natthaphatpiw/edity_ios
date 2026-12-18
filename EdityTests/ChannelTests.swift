import Foundation
import Testing
@testable import Edity

/// What the page of the creator's own TikTok numbers reads out of the days and clips the server sends.
struct ChannelTests {
    private func day(_ d: String, _ followers: Double?, likes: Double? = nil) -> ChannelDay {
        var x = ChannelDay()
        (x.day, x.followers, x.likes) = (d, followers, likes)
        return x
    }
    private func clip(_ id: String, views: Double, likes: Double = 0, pct: Double? = nil) -> ChannelClip {
        var x = ChannelClip()
        (x.id, x.views, x.likes, x.engagementPct) = (id, views, likes, pct)
        return x
    }

    @Test func todayIsTheThaiDay() {
        // 18:30 in London is the next day in Bangkok
        #expect(ChannelNumbers.today(Date(timeIntervalSince1970: 1_797_618_600)) == "2026-12-19")
        #expect(ChannelNumbers.today(Date(timeIntervalSince1970: 1_797_588_000)) == "2026-12-18")
    }

    @Test func daysThatWereNotGivenAreNotFilledIn() {
        let days = [day("2026-12-01", 100, likes: 5), day("2026-12-05", nil, likes: 9), day("2026-12-09", 130)]
        #expect(ChannelNumbers.series(days, .followers).map(\.value) == [100, 130])
        #expect(ChannelNumbers.series(days, .likes).map(\.day) == ["2026-12-01", "2026-12-05"])
        #expect(ChannelNumbers.series(days, .videos).isEmpty)
    }

    @Test func theChangeLooksBackThirtyDays() {
        func change(_ list: [(String, Double)]) -> String? { ChannelNumbers.change(list.map { ChannelPoint(day: $0.0, value: $0.1) })?.text }
        #expect(change([("2026-12-18", 100)]) == nil)
        #expect(change([("2026-10-01", 10), ("2026-11-20", 1000), ("2026-12-18", 1320)]) == "เพิ่ม 320 ใน 28 วัน")
        #expect(change([("2026-12-11", 1320), ("2026-12-18", 1300)]) == "ลด 20 ใน 7 วัน")
        #expect(change([("2026-12-11", 1300), ("2026-12-18", 1300)]) == "เท่าเดิม ใน 7 วัน")
        // the only other day is longer ago than that
        #expect(change([("2026-10-01", 10), ("2026-12-18", 1320)]) == nil)
    }

    @Test func theScaleHasRoundNumbersAroundTheLine() {
        #expect(ChannelNumbers.ticks([11_890, 12_398]) == [11_800, 12_000, 12_200, 12_400])
        #expect(ChannelNumbers.ticks([0, 3]) == [0, 1, 2, 3])
        let flat = ChannelNumbers.ticks([12_000, 12_000])
        #expect(flat.count >= 3 && flat.first! < 12_000 && flat.last! > 12_000)
        #expect(ChannelNumbers.ticks([0, 0]).first == 0 && ChannelNumbers.ticks([]) == [0, 1, 2])
        // close together, the whole number is written; far apart the short one
        #expect(ChannelNumbers.tick(12_200, of: [11_800, 12_400]) == "12,200" && ChannelNumbers.tick(20_000, of: [0, 40_000]) == Fmt.count(20_000))
    }

    @Test func namesOfDaysDoNotTouch() {
        let points = (0..<9).map { i in ChannelPoint(day: ChannelNumbers.today(Date(timeIntervalSince1970: 1_797_588_000 - Double(8 - i) * 6 * 86_400)), value: 1) }
        let named = ChannelNumbers.named(points, width: 262)
        #expect(named == [points[2], points[5], points[8]])
        #expect(ChannelNumbers.named([points[0], points[8]], width: 262) == [points[0], points[8]])
        #expect(ChannelNumbers.named(points, width: 0).isEmpty && ChannelNumbers.named([points[0]], width: 262) == [points[0]])
        // the first of two days that follow each other closely goes without
        #expect(ChannelNumbers.named(Array(points.prefix(2)), width: 100) == [points[1]])
    }

    @Test func clipsAreSortedAndAveraged() {
        let clips = [clip("a", views: 100, likes: 10, pct: 10), clip("b", views: 900, likes: 9, pct: 1), clip("c", views: 900, likes: 18, pct: 2), clip("d", views: 0)]
        #expect(ChannelNumbers.sorted(clips, .new).map(\.id) == ["a", "b", "c", "d"])
        #expect(ChannelNumbers.sorted(clips, .views).map(\.id) == ["b", "c", "a", "d"])
        #expect(ChannelNumbers.sorted(clips, .engagement).map(\.id) == ["a", "c", "b", "d"])
        #expect(ChannelNumbers.average(clips) == "ยอดดูเฉลี่ย \(Fmt.count(633)) มีส่วนร่วม 1.9%")
        #expect(ChannelNumbers.average([clips[0], clips[3]]) == nil)
    }

    @Test func theWayBackFromTikTok() throws {
        #expect(try ChannelLink.answer(URL(string: "edity://hub/channel/connected?code=abc%2Fd&state=app.1")!) == ["code": "abc/d", "state": "app.1"])
        for s in ["edity://hub/channel/connected?error=access_denied&state=app.1", "edity://hub/channel/connected?code=abc", "edity://auth/done?code=a&state=b"] {
            #expect(throws: APIError.self) { try ChannelLink.answer(URL(string: s)!) }
        }
    }

    @Test @MainActor func onlyALinkOfTikTokIsAClip() {
        #expect(ChannelClipForm.badLink(" https://vt.tiktok.com/ZS1/ ") == nil && ChannelClipForm.badLink("https://www.TikTok.com/@a/video/1") == nil)
        #expect(ChannelClipForm.badLink("  ") != nil && ChannelClipForm.badLink("https://youtu.be/1") != nil)
    }

    @Test func whatIsTypedIsAskedForOnce() {
        var d = ChannelNumbersDraft()
        #expect(d.badAccount != nil && d.badFollowers != nil)
        (d.account, d.followers) = ("@name", 0)
        #expect(d.badAccount == nil && d.badFollowers == nil)
    }
}
