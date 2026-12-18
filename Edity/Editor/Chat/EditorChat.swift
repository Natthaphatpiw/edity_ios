import SwiftUI

/// The conversation with Edity about the open project. A first request, or one that needs a new plan, cuts the whole clip with the studio's own
/// `CutWork`; anything else changes only what was asked for. Either way the result is one step of undo.
/// A request is written down as it goes (`HeldCut`): when the room or the app was closed in the middle, it goes on the next time the project opens.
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
        /// it stopped and can go on
        var held: HeldState?
        /// it was begun before the room was closed
        var resumed = false
        /// the project the cut became, when the open one could not take it
        var beside: String?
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
    /// the project the request is about, as `EditorModel.opened` counts them
    @ObservationIgnored private var room = 0
    /// the request being done as it is written down, and its steps on the server
    @ObservationIgnored private var asked: HeldCut?
    @ObservationIgnored private var run: AIRun?
    /// the app may be closed: this request goes on later
    private(set) var keeping = false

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
        settle()
        perform(HeldCut(run: AIRun.Kept(projectId: model.project.id), words: words, prompt: full, about: model.clip.map(Self.name), whole: whole || !edited, tier: tier, selection: model.selection, time: model.time))
    }

    private func perform(_ h: HeldCut, resumed: Bool = false) {
        show(h, Answer(resumed: resumed))
        let mine = next - 1, run = AIRun(h.run)
        (asked, self.run, busy, shown, steps, room) = (h, run, true, 0, [CutStep(name: .revise)], model.opened)
        tick()
        task = Task {
            let hold = UIApplication.shared.beginBackgroundTask(withName: "chat")
            defer { UIApplication.shared.endBackgroundTask(hold) }
            do {
                await AI.shared.load()
                try run.check()
                let s = AI.shared.status
                keeping = s?.resume == true
                run.changed = { self.keep(run) }
                keep(run)
                if h.whole || s?.configured != true { try await cut(h, run, mine) } else if try await !change(h, run, mine) {
                    asked?.whole = true
                    keep(run)
                    try await cut(h, run, mine)
                }
                model.saveNow()
                drop(run)
                answer(mine) { $0.done = true }
                Haptic.done()
            } catch {
                // left for later: nothing is said, and what was done is kept
                if run.leaving { return }
                let stopped = Task.isCancelled || error is CancellationError
                var held: HeldState?
                if stopped || (!run.begun && !resumed) { drop(run) } else if keeping || resumed {
                    keeping = true
                    let e = error.api, why = error.thai ?? "ทำไม่สำเร็จ ลองใหม่อีกครั้ง"
                    // signing in again or a lost connection is no reason to ask: it goes on by itself the next time
                    asked?.stopped = e?.expired == true ? .expired : e?.outOfCredits == true ? .credits : e?.offline == true || e?.needsSignIn == true ? nil : .failed(why)
                    keep(run)
                    held = asked?.stopped == nil ? .offline : asked?.state
                }
                answer(mine) { $0.done = true; $0.trouble = stopped ? "ยกเลิกแล้ว" : error.thai ?? "ทำไม่สำเร็จ ลองใหม่อีกครั้ง"; $0.held = held }
                if !stopped { Haptic.failed() }
            }
            ticker?.cancel()
            (busy, keeping, questions, waiting) = (false, false, nil, nil)
            await count(run, mine)
        }
    }

    private func show(_ h: HeldCut, _ a: Answer) {
        messages.append(Message(id: next, words: h.words, about: h.about))
        messages.append(Message(id: next + 1, answer: a))
        next += 2
    }

    // MARK: going on later

    @ObservationIgnored private var shelf = Projects.shared.held

    private func keep(_ r: AIRun) {
        guard keeping, r === run, !r.leaving, var h = asked else { return }
        h.run = r.kept
        if h.whole, let work, work.run === r { h.work = work.kept }
        asked = h
        shelf.save(h, r.kept.projectId)
    }
    private func drop(_ r: AIRun) { if r === run { keeping = false; shelf.drop(r.kept.projectId) } }

    /// The project opened: a request that was under way on it goes on, one that stopped is shown with a way to go on.
    func goOn() { goOn(Session.shared.signedIn) }
    func goOn(_ signedIn: Bool) {
        guard !busy, signedIn, !messages.contains(where: { $0.answer?.held != nil }), let h = shelf.open(model.project.id) else { return }
        var state = lost(h) ? .lost : h.state
        if state != .lost, let k = h.work, !model.project.holds(k.footage) {
            if k.project.holds(k.footage) { return goOnBeside(k.project) }
            state = .lost
        }
        model.panel = .chat
        if state == .going || state == .ready { return perform(h, resumed: true) }
        let why = if case .failed(let w) = state { w } else { state.title }
        show(h, Answer(done: true, trouble: why, held: state))
    }
    /// Footage the request needs was taken out of the project since. That one stays as it is, and the request goes on with the project as it was then.
    private func goOnBeside(_ then: Project) {
        let old = model.project.id, p = then.aside
        Projects.shared.save(p)
        shelf.move(old, to: p.id)
        model.open(p)
        model.say("ฟุตเทจของงานที่ AI ทำค้างไว้ถูกเอาออกจากโปรเจกต์แล้ว จึงทำต่อในโปรเจกต์แยก")
    }
    private func lost(_ h: HeldCut) -> Bool { !(h.work?.files ?? []).allSatisfy { FileManager.default.fileExists(atPath: $0.url.path) } }

    /// the button under a request that stopped
    func again() {
        guard !busy, var h = shelf.open(model.project.id) else { return }
        forget()
        if h.state == .expired { h.run = AIRun.Kept(projectId: h.run.projectId) }
        h.stopped = nil
        perform(h, resumed: !h.run.jobs.isEmpty)
    }
    /// takes the stopped request out of the conversation, with its words
    private func forget() {
        guard let i = messages.firstIndex(where: { $0.answer?.held != nil }) else { return }
        messages.removeSubrange(max(0, i - 1)...i)
    }
    /// something else is asked instead of going on
    private func settle() {
        guard let i = messages.firstIndex(where: { $0.answer?.held != nil }) else { return }
        messages[i].answer?.held = nil
        shelf.discard(model.project.id)
    }
    /// the person does not want it any more
    func giveUp() { shelf.discard(model.project.id); withAnimation(.move) { forget() } }

    /// The room closes, or shows another project: the request waits for the next time this one opens.
    func leave() {
        if keeping { run?.leaving = true; keeping = false }
        stop()
        (busy, work) = (false, nil)
        ticker?.cancel()
    }
    /// another project is open now: the conversation is about that one
    func turn() {
        leave()
        shelf = Projects.shared.held
        messages = []
        goOn()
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
        settle()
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
    private func change(_ h: HeldCut, _ run: AIRun, _ mine: Int) async throws -> Bool {
        steps = [CutStep(name: .revise, state: .running), CutStep(name: .apply)]
        if !run.begun { API.quietly("POST", "/v1/me/memory/events", JSONValue.object(["kind": "revise", "text": .string(h.prompt)])) }
        let timeline = try await EditStep.run("timeline", ["project": EditStep.slim(model.project), "selection": .list(h.selection.map { .string($0) }), "playhead": .number(h.time)])["timeline"]
        let r = try await AIStage.run("revise", ["request": .string(h.prompt), "timeline": timeline ?? .null, "tier": .string(h.tier.rawValue)], in: run)["result"]
        guard r?["action"]?.string != "replan", let patches = r?["patches"]?.list, !patches.isEmpty else { return false }
        steps = [CutStep(name: .revise, state: .done), CutStep(name: .apply, state: .running)]
        var a = JSONValue.null, sent = model.project, tries = 0
        // what was changed by hand while the AI was at work is built upon, not lost
        repeat {
            guard tries < 5 else { throw APIError(status: 409, message: "คลิปถูกแก้อยู่ตลอด น้อง Edity จึงยังไม่ลงมือ พักมือสักครู่แล้วลองอีกครั้ง") }
            tries += 1
            try await atRest()
            sent = model.project
            a = try await EditStep.run("apply", ["project": EditStep.slim(sent), "patches": .list(patches)])
            try await atRest()
        } while model.project.timeline != sent.timeline
        let applied = a["applied"]?.number ?? 0
        // what the hand has open stays open
        if applied > 0, let p = a["project"]?.decoded(Project.self) { take(p, select: model.selection.filter { p.clip($0) != nil }) }
        answer(mine) {
            $0.reply = withoutPictographs(plainWords(r?["reply"]?.string ?? ""))
            $0.warnings = (a["warnings"]?.list ?? []).compactMap(\.string)
            $0.depth = applied > 0 ? model.past.count : nil
        }
        return true
    }

    /// Cuts the whole clip anew from its footage.
    private func cut(_ h: HeldCut, _ run: AIRun, _ mine: Int) async throws {
        let prompt = h.prompt
        if let k = h.work { work = CutWork(k, run: run) } else { try await prepare(prompt, h.tier, run) }
        guard let work else { return }
        work.use(model.project)
        keep(run)
        steps = work.steps
        work.say = { [weak self] s in
            guard let self else { return }
            if let i = steps.firstIndex(where: { $0.name == s.name }) { steps[i] = s } else { steps.append(s) }
        }
        // what was changed by hand while the AI was thinking is built upon, not lost; without the footage there is nothing to build upon
        work.latest = { [weak self, weak work] in
            guard let self, let work else { throw CancellationError() }
            try await atRest()
            return model.project.holds(work.kept.footage) ? Self.merge(model.project, notes: work.project) : nil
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
        try here()
        guard let base = work.base, Self.merge(model.project, notes: base).timeline == base.timeline else { return beside(work, mine) }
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

    /// the work for a new request: what was learnt about the same footage is used again
    private func prepare(_ prompt: String, _ tier: CutOrder.Tier, _ run: AIRun) async throws {
        let order = try await self.order(prompt, tier)
        let changed = run.changed
        if let old = work, old.order.clips == order.clips, old.order.pictures == order.pictures, old.order.extras == order.extras, old.order.tier == order.tier {} else { work = CutWork(order) }
        work?.begin(run)
        run.changed = changed
        work?.next(prompt)
    }

    /// the request is about the project it was asked on: another one that was opened meanwhile is not touched
    private func here() throws {
        try Task.checkCancellation()
        if model.opened != room { run?.leaving = true; throw CancellationError() }
    }
    private func atRest() async throws {
        try here()
        try await model.still()
        try here()
    }

    /// Footage of the cut was taken out of the open project, or it never stood still: that one stays as it is, and the cut is a project of its own.
    private func beside(_ work: CutWork, _ mine: Int) {
        let p = work.project.aside
        Projects.shared.save(p)
        answer(mine) {
            $0.reply = "ระหว่างที่ตัด โปรเจกต์นี้ถูกแก้จนใส่คลิปใหม่ลงไปไม่ได้ ของที่คุณทำไว้อยู่ครบ ส่วนคลิปที่ตัดเสร็จเก็บเป็นอีกโปรเจกต์ชื่อ “\(p.name)”"
            $0.beside = p.id
        }
    }
    func open(beside id: String) {
        guard !busy, let p = Projects.shared.open(id) else { return model.say("ไม่พบโปรเจกต์นี้แล้ว", .bad) }
        model.open(p)
    }

    private func take(_ p: Project, select: [String] = []) {
        model.commit(select: select) { now in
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
    private func order(_ prompt: String, _ tier: CutOrder.Tier) async throws -> CutOrder {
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

    private func count(_ run: AIRun, _ mine: Int) async {
        if let c: CreditSummary = try? await API.get("/v1/credits", ["run": run.id]), let spent = c.runSpent, spent > 0 { answer(mine) { $0.spent = (spent, c.credits, c.free) } }
        await Session.shared.refresh()
    }
}

private extension CutStep.Name {
    var weightInChat: Double { self == .revise ? 70 : CutStep(name: self).weight }
}
