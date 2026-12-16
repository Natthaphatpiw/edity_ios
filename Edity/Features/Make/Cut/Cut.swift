import AVFoundation
import Observation
import UIKit

/// The clip น้อง Edity is working on. It lives outside the screens: its cover can be closed and opened again while it runs.
@MainActor @Observable
final class Cut {
    static let shared = Cut()
    enum Phase: Equatable { case idle, working, asking, rendering, signIn, credits, done, failed(String) }
    private enum Job { case cut, revise(String), render }

    private(set) var phase = Phase.idle
    private(set) var order: CutOrder?
    private(set) var steps: [CutStep] = []
    private(set) var questions: CutQuestions?
    /// the finished file, and everything that belongs to it
    private(set) var file: MediaFile?
    private(set) var made: CutWork.Made?
    private(set) var project: Project?
    private(set) var style: StyleDNA?
    private(set) var credits: [ImageCredit] = []
    /// what Edity answered to the last change
    private(set) var reply: String?
    /// the free look at the first 15 seconds, not the clip itself
    private(set) var preview = false
    private(set) var revising = false
    /// what the server said when a free look was refused
    private(set) var refused: String?
    private(set) var startedAt = Date.now
    private(set) var shown = 0.0
    private(set) var run = 0

    @ObservationIgnored private var work: CutWork?
    @ObservationIgnored private var job = Job.cut
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var waiting: CheckedContinuation<CutQuestions.Reply, Error>?
    @ObservationIgnored private var rendered = 0.0
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var leftAt = Date.distantPast

    private init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { Cut.shared.leftAt = .now } }
    }

    var busy: Bool { phase == .working || phase == .asking || phase == .rendering }
    /// something is going on or waiting to be looked at
    var open: Bool { phase != .idle }
    var lines: [CutLine] { CutLine.all(steps, rendering: phase == .rendering) }

    private var overall: Double {
        if phase == .rendering { return 0.85 + 0.15 * rendered }
        let all = steps.reduce(0) { $0 + $1.weight }
        return all > 0 ? 0.85 * steps.reduce(0) { $0 + $1.weight * $1.share } / all : 0
    }

    // MARK: starting and stopping

    func start(_ o: CutOrder, preview: Bool = false) {
        stop()
        clear()
        order = o
        self.preview = preview
        job = .cut
        // the AI works on an account: ask before the slow part, the clips stay where they are
        guard Session.shared.signedIn else { phase = .signIn; return }
        go { [self] in
            if preview {
                let w = CutWork(o, clips: [try await Self.opening(of: o.clips[0])], preview: true)
                let _: JSONValue = try await API.send("POST", "/v1/ai/preview", [String: String](), run: w.run)
                work = w
            } else { work = CutWork(o) }
        }
    }

    /// goes on where it stopped; nothing that was done is done (or paid for) again
    func again() { if work == nil, let order { start(order, preview: preview) } else { go() } }

    func revise(_ text: String) { let t = text.trimmingCharacters(in: .whitespacesAndNewlines); guard !t.isEmpty, !busy, work != nil else { return }; job = .revise(t); revising = true; go() }
    /// the whole cut once more, after a plain one stood in for the AI
    func redo() { guard let work, let order else { return }; work.next(order.prompt(order.words)); job = .cut; revising = true; go() }

    func reply(_ r: CutQuestions.Reply) { questions = nil; phase = .working; waiting?.resume(returning: r); waiting = nil }

    /// stops the work; with a finished clip on screen it stays there
    func cancel() { stop(); if file == nil { clear() } else { phase = .done; revising = false } }

    /// done with this clip: the desk is free for the next one
    func reset() { stop(); clear() }

    private func stop() { task?.cancel(); task = nil; waiting?.resume(throwing: CancellationError()); waiting = nil; questions = nil; ticker?.cancel(); rest() }

    private func clear() {
        if preview, let w = work, let o = order { for f in w.clips where !o.clips.contains(f) { MediaFile.discard(f) } }
        work = nil; order = nil; file = nil; made = nil; project = nil; style = nil; credits = []; reply = nil; preview = false; revising = false; refused = nil; steps = []; phase = .idle
    }

    // MARK: the work itself

    private func go(_ prepare: (() async throws -> Void)? = nil) {
        task?.cancel()
        startedAt = .now; rendered = 0; run += 1; refused = nil
        steps = work?.steps ?? [CutStep(name: .signals, state: .running)]
        phase = .working
        UIApplication.shared.isIdleTimerDisabled = true
        let mine = run
        tick(mine)
        task = Task {
            let hold = UIApplication.shared.beginBackgroundTask(withName: "cut")
            defer { UIApplication.shared.endBackgroundTask(hold) }
            var prepare = prepare
            while true {
                let began = Date.now
                do {
                    if let p = prepare { try await p(); prepare = nil }
                    try await step()
                    break
                } catch {
                    guard mine == run, !Task.isCancelled else { return }
                    // the phone cut the line while the app was away: go on as soon as it is back
                    if error.api?.offline == true, leftAt > began { while UIApplication.shared.applicationState != .active { try? await Task.sleep(for: .milliseconds(500)) }; if Task.isCancelled { return }; continue }
                    return fail(error)
                }
            }
            guard mine == run else { return }
            phase = .done; revising = false
            // the desk is free for the next clip, unless it was changed meanwhile
            if !preview, CutDesk.shared.order == order { CutDesk.shared.clear() }
            rest()
            Haptic.done()
            AccessibilityNotification.Announcement("คลิปพร้อมแล้ว").post()
            await Session.shared.refresh()
        }
    }

    private func step() async throws {
        guard let work else { return }
        work.say = { [weak self] s in guard let self else { return }; if let i = steps.firstIndex(where: { $0.name == s.name }) { steps[i] = s } else { steps.append(s) } }
        work.ask = { [weak self] q in
            guard let me = self else { throw CancellationError() }
            return try await withCheckedThrowingContinuation { c in
                if Task.isCancelled { return c.resume(throwing: CancellationError()) }
                me.waiting = c; me.questions = q; me.phase = .asking
                Haptic.tap()
            }
        }
        if case .revise(let text) = job {
            steps = [CutStep(name: .revise), CutStep(name: .apply)]
            if let p = project.flatMap({ Projects.shared.open($0.id) }) { work.use(p) }
            if let said = work.made?.plain == true ? nil : try await work.revise(text) { reply = said; made = work.made; project = work.project; job = .render } else { work.next(text); job = .cut }
        }
        if case .cut = job {
            steps = work.steps
            let again = file != nil
            try await work.cut()
            made = work.made; project = work.project; credits = work.credits
            style = work.style?.decoded()
            reply = again ? work.made?.summary : nil
            job = .render
        }
        try Task.checkCancellation()
        phase = .rendering
        // a free look is only for watching: it never becomes a project
        if !preview { Projects.shared.save(work.project, cover: await VideoExport.cover(of: work.project)) }
        let wide = work.project.aspectRatio.frame
        let url = try await VideoExport.run(project: work.project, size: preview ? CGSize(width: wide.width * 2 / 3, height: wide.height * 2 / 3) : nil, quality: preview ? .small : .high, limit: preview ? 15 : nil, watermark: preview ? "ตัวอย่างจาก Edity" : nil) { [weak self] p in self?.rendered = p }
        try Task.checkCancellation()
        file = try await MediaFile.measure(url, id: MediaFile.newId("cut"), name: "edity-\(String(Int(Date.now.timeIntervalSince1970), radix: 36)).\(url.pathExtension)")
        if !preview, let t = work.project.templateId { API.quietly("POST", "/v1/templates/\(t)/export") }
    }

    private func fail(_ e: Error) {
        rest()
        guard let text = e.thai else { cancel(); return }
        if let a = e.api {
            if a.needsSignIn { phase = .signIn; return }
            if a.outOfCredits || a.aiBlocked { if preview, work == nil { refused = a.message }; phase = .credits; Task { await Session.shared.refresh() }; return }
        }
        Haptic.failed()
        phase = .failed(text)
    }

    private func rest() { ticker?.cancel(); UIApplication.shared.isIdleTimerDisabled = false }

    private func tick(_ mine: Int) {
        ticker?.cancel()
        shown = 0
        var eased = EasedProgress()
        ticker = Task { while !Task.isCancelled, mine == run { eased.tick(to: overall, moving: phase != .asking); if eased.shown != shown { shown = eased.shown }; try? await Task.sleep(for: .milliseconds(200)) } }
    }

    /// the first 24 seconds of a clip as a small file of its own: what the free look works on
    private static func opening(of f: MediaFile, seconds: Double = 24) async throws -> MediaFile {
        guard f.duration > seconds else { return f }
        guard let x = AVAssetExportSession(asset: AVURLAsset(url: f.url), presetName: AVAssetExportPreset1280x720) else { return f }
        x.timeRange = CMTimeRange(start: .zero, duration: CMTime(seconds: seconds, preferredTimescale: 600))
        let id = MediaFile.newId("ast"), to = MediaFile.folder.appending(path: "\(id).mp4")
        try await x.export(to: to, as: .mp4)
        return try await MediaFile.measure(to, id: id, name: f.name)
    }
}

extension AspectRatio {
    var shape: CGFloat { frame.width / frame.height }
}

extension MediaFile {
    /// removes a file that was picked and is no longer wanted, unless a project on this phone plays it
    @MainActor static func discard(_ f: MediaFile) {
        let cut = Cut.shared.order
        guard f.url.path().contains("/media/"), f != cut?.reference, !(cut?.clips.contains(f) ?? false), !((cut?.pictures ?? []) + (cut?.extras ?? [])).contains(where: { $0.file == f }), !Projects.shared.cards.contains(where: { Projects.shared.open($0.id)?.assets.contains { $0.id == f.id } == true }) else { return }
        try? FileManager.default.removeItem(at: f.url)
    }
}
