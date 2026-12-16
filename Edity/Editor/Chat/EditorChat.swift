import SwiftUI

/// The conversation with Edity about the open project. A first request, or one that needs a new plan, cuts the whole clip with the studio's own
/// `CutWork`; anything else changes only what was asked for. Either way the result is one step of undo.
@MainActor @Observable
final class EditorChat {
    struct Answer {
        var done = false
        var trouble: String?
        var reply: String?
        var warnings: [String] = []
        var made: CutWork.Made?
        /// the request to send again when the plain cut stood in for the AI
        var again: String?
        /// how long the list of undo steps was right after the change
        var depth: Int?
        var spent: (credits: Double, left: Double, free: Bool)?
    }
    struct Message: Identifiable {
        let id: Int
        var words: String?
        var about: String?
        var answer: Answer?
    }

    private(set) var messages: [Message] = []
    private(set) var busy = false
    private(set) var questions: CutQuestions?
    private(set) var shown = 0.0
    var draft = ""
    var tier = CutOrder.Tier.pro
    var style: String?

    @ObservationIgnored private let model: EditorModel
    @ObservationIgnored private var work: CutWork?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var waiting: CheckedContinuation<CutQuestions.Reply, Error>?
    @ObservationIgnored private var steps: [CutStep] = []
    @ObservationIgnored private var next = 0
    /// AI runs of the request being done, with what they had used before it
    @ObservationIgnored private var runs: [String] = []
    @ObservationIgnored private var paid: [String: Double] = [:]

    init(_ model: EditorModel) { self.model = model }

    var edited: Bool { model.project.clips.contains { $0.aiNote != nil } }

    static func name(_ c: Clip) -> String {
        switch c.type {
        case "text": let t = c.text ?? ""; return "ข้อความ “\(t.count > 22 ? t.prefix(22) + "…" : t)”"
        case "sticker": return "สติกเกอร์"
        case "effect": return "เอฟเฟกต์ \(Labels.effectLabels[c.effect ?? .flash])"
        case "audio": return c.role == "music" ? "เพลง" : c.role == "sfx" ? "เสียงเอฟเฟกต์" : "เสียง"
        case "video": return "คลิปวิดีโอ"
        default: return "รูปภาพ"
        }
    }

    // MARK: asking

    func send(_ text: String, whole: Bool = false, prompt: String? = nil) {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !words.isEmpty else { return }
        guard Session.shared.signedIn else { return Router.shared.signIn { [weak self] in self?.send(text, whole: whole, prompt: prompt) } }
        let full = prompt ?? (style.map { edited ? words : "\(words)\n(สไตล์ที่เลือก: \($0) — \(Labels.stylePresets[$0]))" } ?? words)
        model.pause()
        model.endGesture()
        draft = ""
        messages.append(Message(id: next, words: words, about: model.clip.map(Self.name)))
        messages.append(Message(id: next + 1, answer: Answer()))
        let mine = next + 1
        next += 2
        (busy, shown, runs, steps) = (true, 0, [], [CutStep(name: .revise)])
        tick()
        task = Task {
            let hold = UIApplication.shared.beginBackgroundTask(withName: "chat")
            defer { UIApplication.shared.endBackgroundTask(hold) }
            do {
                await AI.shared.load()
                let ai = AI.shared.status?.configured == true
                if whole || !edited || !ai { try await cut(full, mine) } else if try await !change(full, mine) { try await cut(full, mine) }
                answer(mine) { $0.done = true }
                Haptic.done()
            } catch {
                let stopped = Task.isCancelled || error is CancellationError
                answer(mine) { $0.done = true; $0.trouble = stopped ? "ยกเลิกแล้ว" : error.thai ?? "ทำไม่สำเร็จ ลองใหม่อีกครั้ง" }
                if !stopped { Haptic.failed() }
            }
            ticker?.cancel()
            (busy, questions, waiting) = (false, nil, nil)
            await count(mine)
        }
    }

    func stop() {
        task?.cancel()
        waiting?.resume(throwing: CancellationError())
        waiting = nil
        questions = nil
    }

    func reply(_ r: CutQuestions.Reply) {
        waiting?.resume(returning: r)
        waiting = nil
        withAnimation(.move) { questions = nil }
    }

    /// a fresh conversation: what was learnt about the footage is forgotten too
    func clear() {
        guard !busy else { return }
        messages = []
        work = nil
    }

    /// only while the change is still the last thing that was done
    func canUndo(_ a: Answer) -> Bool { a.depth.map { $0 == model.past.count } ?? false }

    private func answer(_ id: Int, _ edit: (inout Answer) -> Void) {
        guard let i = messages.firstIndex(where: { $0.id == id }), var a = messages[i].answer else { return }
        edit(&a)
        messages[i].answer = a
    }

    // MARK: the work

    /// Changes what was asked for. False: this needs a new plan for the whole clip.
    private func change(_ request: String, _ mine: Int) async throws -> Bool {
        steps = [CutStep(name: .revise, state: .running), CutStep(name: .apply)]
        API.quietly("POST", "/v1/me/memory/events", JSONValue.object(["kind": "revise", "text": .string(request)]))
        let run = AI.newRun()
        runs.append(run)
        let timeline = try await EditStep.run("timeline", ["project": EditStep.slim(model.project), "selection": .list(model.selection.map { .string($0) }), "playhead": .number(model.time)])["timeline"]
        let r = try await AIStage.run("revise", ["request": .string(request), "timeline": timeline ?? .null, "tier": .string(tier.rawValue)], run: run)["result"]
        guard r?["action"]?.string != "replan", let patches = r?["patches"]?.list, !patches.isEmpty else { return false }
        steps = [CutStep(name: .revise, state: .done), CutStep(name: .apply, state: .running)]
        let a = try await EditStep.run("apply", ["project": EditStep.slim(model.project), "patches": .list(patches)])
        try Task.checkCancellation()
        let applied = a["applied"]?.number ?? 0
        if applied > 0, let p = a["project"]?.decoded(Project.self) { take(p) }
        answer(mine) {
            $0.reply = withoutPictographs(plainWords(r?["reply"]?.string ?? ""))
            $0.warnings = (a["warnings"]?.list ?? []).compactMap(\.string)
            $0.depth = applied > 0 ? model.past.count : nil
        }
        return true
    }

    /// Cuts the whole clip anew from its footage.
    private func cut(_ prompt: String, _ mine: Int) async throws {
        let order = try await self.order(prompt)
        let work: CutWork
        if let old = self.work, old.order.clips == order.clips, old.order.pictures == order.pictures, old.order.extras == order.extras, old.order.tier == order.tier { work = old } else { work = CutWork(order) }
        self.work = work
        runs.append(work.run)
        work.next(prompt)
        work.use(model.project)
        steps = work.steps
        work.say = { [weak self, weak work] s in
            guard let self else { return }
            if let i = steps.firstIndex(where: { $0.name == s.name }) { steps[i] = s } else { steps.append(s) }
            // what was changed by hand while the AI was thinking is built upon, not lost
            if s.name == .apply, s.state == .running, let work { work.use(Self.merge(model.project, notes: work.project)) }
        }
        work.ask = { [weak self] q in
            guard let me = self else { throw CancellationError() }
            return try await withCheckedThrowingContinuation { c in
                if Task.isCancelled { return c.resume(throwing: CancellationError()) }
                me.waiting = c
                withAnimation(.move) { me.questions = q }
                me.model.panel = .chat
                Haptic.tap()
            }
        }
        while true {
            do { try await work.cut(); break } catch {
                // the phone cut the line while the app was away: go on as soon as it is back
                guard !Task.isCancelled, error.api?.offline == true, UIApplication.shared.applicationState != .active else { throw error }
                while UIApplication.shared.applicationState != .active { try await Task.sleep(for: .milliseconds(500)) }
            }
        }
        try Task.checkCancellation()
        take(work.project)
        model.seek(0)
        answer(mine) {
            $0.made = work.made
            $0.reply = withoutPictographs(plainWords(work.made?.summary ?? ""))
            $0.warnings = work.made?.warnings ?? []
            $0.again = work.made.map { !$0.fallbacks.isEmpty && !$0.plain } == true ? prompt : nil
            $0.depth = model.past.count
        }
    }

    private func take(_ p: Project) {
        model.commit(select: []) { now in
            var p = p
            (p.id, p.name) = (now.id, now.name)
            return p
        }
    }

    private static func merge(_ now: Project, notes: Project) -> Project {
        var p = now
        for i in p.assets.indices { if let a = notes.asset(p.assets[i].id) { (p.assets[i].picture, p.assets[i].overlay) = (a.picture ?? p.assets[i].picture, a.overlay ?? p.assets[i].overlay) } }
        return p
    }

    /// The footage on the main row, the pictures and extra clips Edity was asked to place.
    private func order(_ prompt: String) async throws -> CutOrder {
        let p = model.project, main = p.main.id
        let byHand = Set(p.clips.filter { $0.trackId != main && $0.aiNote == nil }.compactMap(\.assetId))
        let onMain = p.clips(on: main).filter(\.isVideo).sorted { $0.start < $1.start }.compactMap(\.assetId)
        let uploads = p.assets.filter { $0.source == "upload" && !byHand.contains($0.id) && !onMain.contains($0.id) }
        func told(_ a: MediaAsset) -> Bool { !(a.userPrompt ?? "").trimmingCharacters(in: .whitespaces).isEmpty || a.picture != nil || a.overlay != nil }
        let extras = uploads.filter { $0.isVideo && told($0) }.prefix(CutOrder.maxExtras), pictures = uploads.filter { $0.isImage && told($0) && $0.credit == nil }.prefix(CutOrder.maxPictures)
        var seen = Set<String>()
        var clips = onMain.filter { seen.insert($0).inserted }.compactMap { p.asset($0) }
        if clips.isEmpty { clips = uploads.filter { a in a.isVideo && !extras.contains { $0.id == a.id } } }
        guard !clips.isEmpty else { throw APIError(status: 400, message: "ยังไม่มีวิดีโอในโปรเจกต์ เพิ่มคลิปก่อน แล้วค่อยสั่ง AI") }
        var o = CutOrder()
        o.brief = prompt
        o.platform = p.aspectRatio == .n34 ? .lemon8 : .tiktok
        o.tier = tier
        o.clips = try await files(clips)
        o.pictures = try await zip(files(Array(pictures)), pictures).map { CutOrder.Extra(file: $0, note: $1.userPrompt ?? "") }
        o.extras = try await zip(files(Array(extras)), extras).map { CutOrder.Extra(file: $0, note: $1.userPrompt ?? "") }
        return o
    }

    private func files(_ list: [MediaAsset]) async throws -> [MediaFile] {
        var out: [MediaFile] = []
        for a in list {
            guard await AssetFiles.fetch(a), let url = AssetFiles.url(a) else { throw APIError(status: 400, message: "ไม่พบไฟล์ “\(a.name)” ในเครื่องนี้ เลือกไฟล์อีกครั้งแล้วค่อยสั่ง AI") }
            out.append(try await MediaFile.measure(url, id: a.id, name: a.name))
        }
        return out
    }

    // MARK: how far it is, and what it took

    private func tick() {
        ticker?.cancel()
        var eased = EasedProgress()
        ticker = Task {
            while !Task.isCancelled, busy {
                let all = steps.reduce(0) { $0 + $1.name.weightInChat }, done = steps.reduce(0) { $0 + $1.name.weightInChat * $1.share }
                eased.tick(to: all > 0 ? done / all : 0, moving: questions == nil)
                if eased.shown != shown { shown = eased.shown }
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    private func count(_ mine: Int) async {
        var spent = 0.0, last: CreditSummary?
        for r in Set(runs) {
            guard let c: CreditSummary = try? await API.get("/v1/credits", ["run": r]) else { continue }
            let now = c.runSpent ?? 0
            spent += now - (paid[r] ?? 0)
            paid[r] = now
            last = c
        }
        if let last, spent > 0 { answer(mine) { $0.spent = (spent, last.credits, last.free) } }
        await Session.shared.refresh()
    }
}

private extension CutStep.Name {
    var weightInChat: Double { self == .revise ? 70 : CutStep(name: self).weight }
}
