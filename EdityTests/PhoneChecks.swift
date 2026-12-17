import Testing
@testable import Edity
import Foundation

struct PhoneChecks {
    @MainActor @Test func onlyKnownPushDestinations() {
        for path in ["/orders/ord_1", "/account", "/hub/deals", "/hub/videos", "/studio", "/employer/campaigns", "/employer/packs"] {
            #expect(RemoteAlerts.validPath(path))
            #expect(Route.of(URL(string: "https://www.edityaicreate.com" + path)!) != nil)
        }
        for path in ["/orders/", "/orders/../admin", "/orders/a?token=x", "/admin", "//example.org"] {
            #expect(!RemoteAlerts.validPath(path))
        }
        #expect(RemoteAlerts.topics.count == 6)
        #expect(Hosts.trusted("https://www.edityaicreate.com.invalid").host() != "www.edityaicreate.com.invalid")
    }

    @MainActor @Test func largeTimelineRoundTrip() throws {
        var p = Project(id: "roundtrip", name: "คลิป", fps: 30)
        p.tracks = [TimelineTrack(id: "v"), TimelineTrack(id: "t")]
        p.clips = [Clip(type: "video", id: "v1", trackId: "v", start: 0, duration: 2),
                   Clip(type: "text", id: "caption", trackId: "t", start: 0.5, duration: 1, text: String(repeating: "ก", count: 400_000))]
        let archive = try #require(ClipLibrary.snapshot(p))
        let restored = try #require(archive.decoded(Project.self))
        #expect(restored == p)
        p.clips[1].text = String(repeating: "ก", count: 1_200_000)
        #expect(ClipLibrary.snapshot(p) == nil)
    }
}
