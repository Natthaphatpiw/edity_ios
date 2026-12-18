import CryptoKit
import Foundation

/// What can be heard in a short clip: where it is quiet (measured on the phone), and what is said (read by the AI, for credits).
enum ClipHearing {
    typealias Span = SoundSignals.Span
    struct Line: Codable, Hashable, Sendable { var from: Double; var to: Double; var text: String }

    static func silences(of url: URL) async -> [Span] { await SoundSignals.of(url)?.silences ?? [] }

    private struct Merged: Decodable { struct Clip: Decodable { var transcript: [TimedText]? }; var understanding: [Clip] }

    /// the words of one clip, and the request they are paid under until they are there
    private struct Heard: Codable { var run = AIRun.Kept(); var lines: [Line]? }
    private static let kind = "speech-", most = 40

    /// the same file is the same clip, whatever it is called now
    static func key(of f: MediaFile) async -> String {
        await Task.detached {
            guard let h = try? FileHandle(forReadingFrom: f.url), let head = try? h.read(upToCount: 1 << 20) else { return f.id }
            return "\(Int(f.bytes))-" + SHA256.hash(data: head).prefix(12).map { String(format: "%02x", $0) }.joined()
        }.value
    }

    /// Line by line, in seconds of the clip. A clip is listened to, and paid for, once: what was heard is kept on this phone, and a
    /// request that was cut short goes on under its own run. `key` says which clip it is, `open` gets its file when that is needed.
    @MainActor static func speech(_ key: String, for parent: AIRun? = nil, open: () async throws -> MediaFile) async throws -> [Line] {
        let name = kind + key, home = ToolShelf.folder
        var h: Heard = ToolShelf.read(name, home) ?? Heard()
        if let l = h.lines { return l }
        // what it had is gone: it is listened to anew
        if h.run.old { h = Heard() }
        let run = AIRun(h.run)
        run.parent = parent
        run.changed = { [weak run] in if let run { ToolShelf.write(Heard(run: run.kept), name, home) } }
        do {
            let f = try await open()
            h.lines = try await listen(to: MediaFile(id: "clip-" + key, url: f.url, kind: f.kind, name: f.name, duration: f.duration, width: f.width, height: f.height, hasAudio: f.hasAudio, bytes: f.bytes), run)
        } catch {
            let stopped = Task.isCancelled && !run.leaving
            if stopped { AIStage.letGo(run.id) }
            if stopped || error.api?.expired == true { ToolShelf.drop(name, home) }
            throw error
        }
        h.run = run.kept
        ToolShelf.write(h, name, home)
        ToolShelf.thin(kind, to: most)
        return h.lines ?? []
    }

    @MainActor private static func listen(to f: MediaFile, _ run: AIRun) async throws -> [Line] {
        let quiet = await silences(of: f.url), file = try await AIFile.of(f, run: run.id, log: run)
        func json(_ l: [Span]) -> JSONValue { .list(l.map { ["start": .number($0.start), "end": .number($0.end)] }) }
        var parts: [JSONValue] = []
        for start in stride(from: 0, to: max(0.1, f.duration - 0.05), by: 120) {
            let end = min(f.duration, start + 121.5)
            let seen = try await AIStage.run("analyze", ["file": file.json, "assetName": .string(f.name), "start": .number(start), "end": .number(end), "duration": .number(f.duration),
                                                         "silences": json(quiet.filter { $0.end > start && $0.start < end }).compact, "brief": ["refinedPrompt": "", "contentType": "product-review"], "fps": 1, "tier": "balanced"], in: run, step: "analyze:clip:\(Int(start))")
            parts.append(["win": ["start": .number(start), "end": .number(end)], "analysis": seen["analysis"] ?? .null])
        }
        let all: JSONValue = ["assetId": .string(f.id), "assetName": .string(f.name), "duration": .number(f.duration), "signalSilences": json(quiet), "parts": .list(parts)]
        let m: Merged? = try await EditStep.run("understanding", ["assets": [all]]).decoded()
        return (m?.understanding.first?.transcript ?? []).filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty && $0.end > $0.start }.map { Line(from: $0.start, to: $0.end, text: $0.text) }
    }
}
