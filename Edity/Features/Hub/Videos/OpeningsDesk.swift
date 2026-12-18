import Observation
import SwiftUI

/// The openings of one clip. What the AI picked, and takes that were filmed for it, stay on this phone until the clips are made.
@MainActor @Observable
final class OpeningsDesk {
    struct Ask: Codable, Equatable { var product: String }
    struct Pick: Codable, Identifiable { let id: Int; var on = true; var hook: HookPick; var moves: Bool { hook.to > hook.from } }
    /// filmed openings on their way into clips; `number` is the one the person sees
    struct Takes: Codable {
        struct One: Codable { var number: Int, file: MediaFile, from: Double, to: Double, headline: String }
        var list: [One], bodyFrom: Double, subs: Bool
    }

    private static var all: [String: OpeningsDesk] = [:]
    /// the same one for as long as the app runs: closing the sheet does not stop the work
    static func of(_ v: CreatorVideo) -> OpeningsDesk {
        let key = "\(Projects.shared.key)/\(v.id)"
        if let d = all[key] { return d }
        tidy()
        let d = OpeningsDesk(v)
        all[key] = d
        return d
    }

    let video: CreatorVideo
    @ObservationIgnored private(set) var tool: HeldTool<Ask>!
    var picks: [Pick]? { didSet { keep() } }
    var takes: Takes? { didSet { if let takes { ToolShelf.write(takes, takesFile, home) } else { ToolShelf.drop(takesFile, home) } } }

    @ObservationIgnored private let home = ToolShelf.folder
    private var picksFile: String { "openings-picked-\(video.id)" }
    private var takesFile: String { "openings-takes-\(video.id)" }

    /// filmed openings nobody came back for make room after a week
    private static func tidy() {
        let files = (try? FileManager.default.contentsOfDirectory(at: ToolShelf.folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        for f in files where f.lastPathComponent.hasPrefix("openings-takes-") {
            guard let at = try? f.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate, Date.now.timeIntervalSince(at) > AIRun.week else { continue }
            let name = f.deletingPathExtension().lastPathComponent
            if let t: Takes = ToolShelf.read(name) { ClipVersions.forget(t.list.map(\.file)) }
            ToolShelf.drop(name)
        }
    }

    private init(_ v: CreatorVideo) {
        video = v
        picks = ToolShelf.read("openings-picked-\(v.id)")
        takes = ToolShelf.read("openings-takes-\(v.id)")
        // the files went with the app's storage: there is nothing to go on with
        if let t = takes, !t.list.allSatisfy({ FileManager.default.fileExists(atPath: $0.file.url.path) }) { takes = nil; ToolShelf.drop(takesFile, home) }
        tool = HeldTool("openings-\(v.id)") { [unowned self] in try await choose($0, $1) }
    }

    /// nothing is left to make of them
    private func keep() { if let picks, picks.contains(where: \.on) { ToolShelf.write(picks, picksFile, home) } else { ToolShelf.drop(picksFile, home) } }

    private func choose(_ ask: Ask, _ run: AIRun) async throws {
        var lines = ClipVersions.lines(video)
        if lines.isEmpty {
            tool.label = "กำลังฟังเสียงในคลิป"
            var got: [MediaFile] = []
            defer { ClipVersions.forget(got) }
            lines = try await ClipHearing.speech("video-\(video.id)", for: run) { let f = try await ClipVersions.footage(video, id: "hear_\(video.id)"); got = [f]; return f }
        }
        try Task.checkCancellation()
        tool.label = "กำลังเลือกช่วงเปิด"
        let body: JSONObject = ["title": .string(video.title), "product": .string(ask.product), "durationSec": .number(video.duration), "lines": JSONValue(encoding: lines) ?? []]
        guard let r: HookPicks = try await AIStage.ask("/v1/ai-tools/hooks", body, in: run, step: "hooks").decoded(), !r.picks.isEmpty else { throw APIError(status: 502, message: "เลือกช่วงเปิดไม่สำเร็จ ลองอีกครั้ง") }
        try Task.checkCancellation()
        withAnimation(.move) { picks = r.picks.enumerated().map { Pick(id: $0.offset, hook: $0.element) } }
    }
}
