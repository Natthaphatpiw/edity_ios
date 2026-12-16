import Foundation

/// What can be heard in a short clip: where it is quiet (measured on the phone), and what is said (read by the AI, for credits).
enum ClipHearing {
    typealias Span = SoundSignals.Span
    struct Line: Codable, Hashable, Sendable { var from: Double; var to: Double; var text: String }

    static func silences(of url: URL) async -> [Span] { await SoundSignals.of(url)?.silences ?? [] }

    private struct Merged: Decodable { struct Clip: Decodable { var transcript: [TimedText]? }; var understanding: [Clip] }

    /// line by line, in seconds of the clip
    @MainActor static func speech(in f: MediaFile) async throws -> [Line] {
        let run = AI.newRun(), quiet = await silences(of: f.url), file = try await AIFile.of(f, run: run)
        func json(_ l: [Span]) -> JSONValue { .list(l.map { ["start": .number($0.start), "end": .number($0.end)] }) }
        var parts: [JSONValue] = []
        for start in stride(from: 0, to: max(0.1, f.duration - 0.05), by: 120) {
            let end = min(f.duration, start + 121.5)
            let seen = try await AIStage.run("analyze", ["file": file.json, "assetName": .string(f.name), "start": .number(start), "end": .number(end), "duration": .number(f.duration),
                                                         "silences": json(quiet.filter { $0.end > start && $0.start < end }).compact, "brief": ["refinedPrompt": "", "contentType": "product-review"], "fps": 1, "tier": "balanced"], run: run)
            parts.append(["win": ["start": .number(start), "end": .number(end)], "analysis": seen["analysis"] ?? .null])
        }
        let all: JSONValue = ["assetId": .string(f.id), "assetName": .string(f.name), "duration": .number(f.duration), "signalSilences": json(quiet), "parts": .list(parts)]
        let m: Merged? = try await EditStep.run("understanding", ["assets": [all]]).decoded()
        return (m?.understanding.first?.transcript ?? []).filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty && $0.end > $0.start }.map { Line(from: $0.start, to: $0.end, text: $0.text) }
    }
}
