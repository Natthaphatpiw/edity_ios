import AVFoundation
import Darwin
import Foundation
import Testing
@testable import Edity

extension MediaFolder {
/// Phase 4 of the phone plan: exports the shared test projects (made with the website's own timeline operations) so one
/// checker can read every frame code and every beep of the web, iPhone and Android files. Runs only when pointed at a
/// folder that holds `projects/` and `media/`:  TEST_RUNNER_P4_DIR=<folder> [TEST_RUNNER_P4_CASES=e01,e02] xcodebuild test …
/// Writes exports/ios/<case>-<w>x<h>-<fps>.mp4 and logs/ios-run.json there.
@Suite(.serialized) @MainActor struct Phase4Exports {
    static let folder = ProcessInfo.processInfo.environment["P4_DIR"].map { URL(fileURLWithPath: $0) }
    static let only = ProcessInfo.processInfo.environment["P4_CASES"].map { Set($0.split(separator: ",").map(String.init)) }

    struct Spec: Decodable {
        let project: Project
        let exports: [Size]
        struct Size: Decodable { let w: Int; let h: Int; let fps: Int }
    }

    /// the media of a project, where the editor keeps a phone's own files
    private func place(_ p: Project, from media: URL) throws -> [URL] {
        try p.assets.map { a in
            let ext = (a.name as NSString).pathExtension
            let target = MediaFile.folder.appending(path: "\(a.id).\(ext)")
            try? FileManager.default.removeItem(at: target)
            try FileManager.default.copyItem(at: media.appending(path: a.name), to: target)
            return target
        }
    }

    private func spec(_ name: String, in dir: URL) throws -> Spec {
        try JSONDecoder().decode(Spec.self, from: Data(contentsOf: dir.appending(path: "projects/\(name).json")))
    }

    @Test(.enabled(if: folder != nil)) func exportEveryCase() async throws {
        let dir = try #require(Self.folder)
        let out = dir.appending(path: "exports/ios")
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: dir.appending(path: "logs"), withIntermediateDirectories: true)
        let names = try FileManager.default.contentsOfDirectory(atPath: dir.appending(path: "projects").path())
            .filter { $0.hasPrefix("e0") && $0.hasSuffix(".json") }.map { String($0.dropLast(5)) }.sorted()
        var log: [String: [String: String]] = [:]
        for name in names where Self.only?.contains(name) ?? true {
            let s = try spec(name, in: dir)
            let placed = try place(s.project, from: dir.appending(path: "media"))
            defer { placed.forEach { try? FileManager.default.removeItem(at: $0) } }
            for e in s.exports {
                let key = "\(name)-\(e.w)x\(e.h)-\(e.fps)"
                let meter = Meter()
                let start = ContinuousClock.now
                do {
                    let file = try await VideoExport.run(project: s.project, size: CGSize(width: e.w, height: e.h), fps: e.fps)
                    let took = ContinuousClock.now - start
                    let target = out.appending(path: "\(key).mp4")
                    try? FileManager.default.removeItem(at: target)
                    try FileManager.default.moveItem(at: file, to: target)
                    log[key] = ["ms": "\(Int(took / .milliseconds(1)))", "memory_mb": "\(meter.stop())"]
                } catch {
                    _ = meter.stop()
                    log[key] = ["error": String(describing: error)]
                    Issue.record("\(key): \(error)")
                }
            }
        }
        let old = (try? JSONDecoder().decode([String: [String: String]].self, from: Data(contentsOf: dir.appending(path: "logs/ios-run.json")))) ?? [:]
        try JSONEncoder().encode(old.merging(log) { $1 }).write(to: dir.appending(path: "logs/ios-run.json"))
    }

    /// E06: a saved project opens again unchanged; a cancelled export leaves no file and the next one works
    @Test(.enabled(if: folder != nil)) func recovery() async throws {
        let dir = try #require(Self.folder)
        let s = try spec("e02", in: dir)
        let placed = try place(s.project, from: dir.appending(path: "media"))
        defer { placed.forEach { try? FileManager.default.removeItem(at: $0) } }
        var notes: [String: String] = [:]

        // reopen: what was saved comes back the same
        var draft = s.project
        draft.id = "p4_reopen_\(UUID().uuidString.prefix(6))"
        Projects.shared.save(draft)
        let back = try #require(Projects.shared.open(draft.id))
        #expect(back == draft)
        notes["reopen"] = back == draft ? "same project after saving and opening" : "changed"
        Projects.shared.delete(draft.id)
        // deleting the draft takes its footage with it when no other draft uses it; put the test's copies back
        notes["delete"] = placed.allSatisfy { !FileManager.default.fileExists(atPath: $0.path()) } ? "draft and its own footage removed" : "footage kept"
        _ = try place(s.project, from: dir.appending(path: "media"))

        // cancel part way, then again from the start
        let before = Set((try? FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path())) ?? [])
        let job = Task { try await VideoExport.run(project: s.project, size: CGSize(width: 360, height: 640), fps: 30) }
        try await Task.sleep(for: .milliseconds(400))
        job.cancel()
        switch await job.result {
        case .success(let url):
            notes["cancel"] = "finished before the cancel arrived"
            try? FileManager.default.removeItem(at: url)
        case .failure(let error):
            notes["cancel"] = "stopped: \(type(of: error))"
        }
        let after = Set((try? FileManager.default.contentsOfDirectory(atPath: FileManager.default.temporaryDirectory.path())) ?? [])
        let left = after.subtracting(before).filter { $0.hasSuffix(".mp4") || $0.hasSuffix(".mov") }
        #expect(left.isEmpty, "a cancelled export left \(left)")
        notes["left_behind"] = left.isEmpty ? "nothing" : left.joined(separator: ",")
        let again = try await VideoExport.run(project: s.project, size: CGSize(width: 360, height: 640), fps: 30)
        let movie = AVURLAsset(url: again)
        let seconds = try await movie.load(.duration).seconds
        #expect(abs(seconds - 11) < 0.05)
        notes["retry"] = String(format: "ok, %.3f s", seconds)
        try? FileManager.default.removeItem(at: again)

        // the footage is gone: the export stops and says so
        placed.forEach { try? FileManager.default.removeItem(at: $0) }
        do {
            let url = try await VideoExport.run(project: s.project, size: CGSize(width: 360, height: 640), fps: 30)
            try? FileManager.default.removeItem(at: url)
            notes["missing"] = "exported (wrong)"
            Issue.record("missing footage was exported")
        } catch let e as APIError {
            notes["missing"] = "refused: \(e.message)"
        }
        try JSONEncoder().encode(notes).write(to: dir.appending(path: "logs/ios-recovery.json"))
    }
}

/// the most memory the test process held above where it started, sampled ten times a second
private final class Meter: @unchecked Sendable {
    private let lock = NSLock()
    private var base = 0, peak = 0
    private var timer: DispatchSourceTimer?
    init() {
        base = Self.resident()
        peak = base
        let t = DispatchSource.makeTimerSource(queue: .global())
        t.schedule(deadline: .now(), repeating: .milliseconds(100))
        t.setEventHandler { [weak self] in
            guard let self else { return }
            let now = Self.resident()
            self.lock.withLock { self.peak = max(self.peak, now) }
        }
        t.resume()
        timer = t
    }
    func stop() -> Int {
        timer?.cancel()
        return lock.withLock { (peak - base) / 1_000_000 }
    }
    static func resident() -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let r = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) } }
        return r == KERN_SUCCESS ? Int(info.phys_footprint) : 0
    }
}
}
