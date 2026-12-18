import Foundation

/// One clip being cut: the order, and everything worked out for it so far. The order of the stages and what happens when one
/// fails is the web's (`lib/ai/pipeline-client.ts`); a second try goes on from what is already here.
@MainActor
final class CutWork {
    let order: CutOrder
    let preview: Bool
    /// the request being done, as the server knows it
    private(set) var run: AIRun
    private(set) var project: Project
    let clips: [MediaFile]
    private var pictures: [CutOrder.Extra], extras: [CutOrder.Extra]

    // worked out once for the footage
    private var signals: [String: SoundSignals] = [:]
    private var parts: [String: JSONValue] = [:]
    private(set) var style: JSONValue?
    private var understanding: JSONValue?
    private var products: [ConfirmProduct] = []
    private var pictureNotes: JSONObject = [:], extraNotes: JSONObject = [:]
    /// the footage was read well enough to build the next request on it
    private var known = false

    // worked out for the request being done
    struct Request: Codable { var prompt: String; var follows: Bool; var typed: String; var brief: JSONValue?; var named = false, decided = false; var questions: JSONValue?; var reply: CutQuestions.Reply?; var summary: String?; var draft: JSONValue?; var script: JSONValue?; var settled = false }
    private var now: Request
    private var brief: JSONValue?
    private var preferences: JSONValue?
    private var holdCards = false

    // what the result page says
    private(set) var made: Made?
    struct Made: Codable {
        var summary = "", stats = CompileStats(), warnings: [String] = []
        /// stages the AI could not do, and why: the plain cut stood in for them
        var fallbacks: [CutStep.Name] = [], reasons: [String] = []
        var plain = false
    }
    private var warnings: [String] = [], fallbacks: [CutStep.Name] = [], reasons: [String] = []

    var say: (CutStep) -> Void = { _ in }
    var ask: (CutQuestions) async throws -> CutQuestions.Reply = { $0.skipped }
    /// The project as it stands now, in a room where somebody goes on working on it. nil: the cut is made into the one the request was about.
    var latest: () async throws -> Project? = { nil }
    /// the one the cut was made into
    private(set) var base: Project?

    private var tier: String { preview ? "balanced" : order.tier.rawValue }
    private var ids: JSONValue { .list(clips.map { .string($0.id) }) }

    /// `clips` stands in for the order's own files in the free look at the first seconds
    init(_ order: CutOrder, clips: [MediaFile]? = nil, preview: Bool = false) {
        self.order = order
        self.preview = preview
        self.clips = clips ?? order.clips
        pictures = preview ? [] : order.pictures
        extras = preview ? [] : order.extras
        project = PlainProject.make(order.projectName, aspect: order.aspect, clips: self.clips, bin: (pictures + extras).map { ($0.file, $0.note) })
        now = Request(prompt: order.firstPrompt, follows: false, typed: order.firstPrompt)
        run = AIRun(projectId: project.id)
    }

    // MARK: kept for later

    /// What was worked out so far, as it is written down while the AI works.
    struct Kept: Codable {
        var order: CutOrder, clips: [MediaFile], preview: Bool, project: Project, now: Request, known: Bool, holdCards: Bool
        var parts: [String: JSONValue], style: JSONValue?, understanding: JSONValue?, products: [ConfirmProduct], pictureNotes: JSONObject, extraNotes: JSONObject
        var brief: JSONValue?, preferences: JSONValue?, made: Made?
        var files: [MediaFile] { order.files + clips.filter { !order.clips.contains($0) } }
        /// what it puts on the timeline
        var footage: [MediaFile] { clips + (preview ? [] : (order.pictures + order.extras).map(\.file)) }
    }
    var kept: Kept {
        Kept(order: order, clips: clips, preview: preview, project: project, now: now, known: known, holdCards: holdCards, parts: parts, style: style, understanding: understanding, products: products, pictureNotes: pictureNotes, extraNotes: extraNotes, brief: brief, preferences: preferences, made: made)
    }
    /// goes on with one that was written down
    init(_ k: Kept, run: AIRun) {
        (order, clips, preview, project, now, known, holdCards) = (k.order, k.clips, k.preview, k.project, k.now, k.known, k.holdCards)
        (parts, style, understanding, products, pictureNotes, extraNotes) = (k.parts, k.style, k.understanding, k.products, k.pictureNotes, k.extraNotes)
        (brief, preferences, made) = (k.brief, k.preferences, k.made)
        pictures = k.preview ? [] : k.order.pictures
        extras = k.preview ? [] : k.order.extras
        self.run = run
    }

    /// The next request starts: the steps of one are never taken for those of another.
    func begin(_ r: AIRun? = nil) {
        let r = r ?? AIRun(projectId: project.id)
        guard r !== run else { return }
        r.changed = run.changed
        run.changed = {}
        run = r
    }

    /// a new request for the same footage
    func next(_ prompt: String) { now = Request(prompt: prompt, follows: known, typed: prompt); if !known { preferences = nil; parts = [:]; understanding = nil } }
    func use(_ p: Project) { project = p }

    private func step(_ n: CutStep.Name, _ s: CutStep.State, _ part: Double? = nil) { say(CutStep(name: n, state: s, part: part)); if s == .done { run.changed() } }
    private func stage(_ kind: String, _ body: [String: JSONValue?], step: String? = nil) async throws -> JSONValue { try await AIStage.run(kind, body.compactMapValues { $0 }, in: run, step: step) }
    /// the answer of a step that was asked for before the app was closed: the clip it is about need not be sent again
    private func before(_ step: String) async throws -> JSONValue? { try await AIStage.earlier(step, in: run, free: false)?.result }
    /// a stage failed: go on with the plain way, unless the reason ends the cut
    private func stand(in n: CutStep.Name, for e: Error, _ what: String) throws { if e.stopsCut { throw e }; fallbacks.append(n); reasons.append("\(what): \(e.thai ?? "")") }

    // MARK: the stages in order

    var steps: [CutStep] { ([.signals] + (!now.follows && order.follows ? [.style] : []) + [.refine, .analyze, .clarify, .plan, .review, .apply] as [CutStep.Name]).map { CutStep(name: $0) } }

    func cut() async throws {
        warnings = []; fallbacks = []; reasons = []
        await AI.shared.load()
        try run.check()
        let ai = AI.shared.status?.configured == true
        async let seen = reading(ai)
        step(.signals, .running)
        await listen()
        step(.signals, .done)
        try Task.checkCancellation()
        if !now.follows, order.follows { step(.style, .running); try await readStyle(ai); step(.style, .done) }
        let dna = style?.decoded(StyleDNA.self)
        let words = now.prompt.isEmpty ? dna.map { "ตัดคลิปนี้ให้เหมือนสไตล์คลิปตัวอย่างของฉัน: \($0.summary)" } ?? "ตัดคลิปให้กระชับ ใส่ซับ พร้อมลง TikTok" : now.prompt

        if ai {
            try await refine(words)
            try await watch()
            try await settle(await seen)
            try await decide(words, dna)
            try await plan()
            try await review()
        } else {
            let l = try await local(words, nil)
            now.brief = l["brief"]; now.script = l["script"]
            _ = await seen
            for s in steps where s.name != .apply && s.name != .signals { step(s.name, .done) }
        }
        try Task.checkCancellation()
        try await compile(ai, dna)
    }

    /// 0: what the phone hears by itself
    private func listen() async {
        for f in clips {
            if signals[f.id] == nil { signals[f.id] = f.hasAudio ? await SoundSignals.of(f.url) : nil }
            let s = signals[f.id]
            if !f.hasAudio || s == nil || s?.audioIssue == .noAudio { warnings.append("ไฟล์ \"\(f.name)\" ไม่มีเสียงหรือเสียงเงียบสนิท จึงข้ามการตัดช่วงเงียบอัตโนมัติ ลองตรวจเสียงของไฟล์ต้นฉบับ") }
            else if let s, s.audioIssue == .tooQuiet { warnings.append("ไฟล์ \"\(f.name)\" มีเสียงต้นฉบับเบาผิดปกติ (พีค \(String(format: "%.1f", s.peakDb)) dBFS) จึงข้ามการตัดช่วงเงียบอัตโนมัติเพื่อไม่ให้ตัดพลาด") }
        }
    }

    /// 0.5: the style of the reference clip
    private func readStyle(_ ai: Bool) async throws {
        if let s = order.style { style = JSONValue(encoding: s.dna); return }
        guard style == nil, let f = order.reference else { return }
        guard ai else { warnings.append("ยังอ่านสไตล์จากคลิปตัวอย่างไม่ได้ เพราะไม่ได้เชื่อมต่อ AI ระบบตัดตามค่าเริ่มต้นแทน"); return }
        do {
            if let was = try await before("style-reference") { style = was["dna"]; return }
            let file = try await AIFile.of(f, run: run.id, log: run)
            style = try await stage("style-reference", ["file": file.json, "name": .string(f.name), "duration": .number(f.duration), "note": now.prompt.isEmpty ? nil : .string(now.prompt), "tier": .string(tier)])["dna"]
        } catch { if error.stopsCut { throw error }; warnings.append("อ่านสไตล์จากคลิปตัวอย่างไม่สำเร็จ: \(error.thai ?? "")") }
    }

    private func local(_ words: String, _ brief: JSONValue?) async throws -> JSONValue {
        let heard = signals.mapValues { JSONValue.object(["silences": JSONValue(encoding: $0.silences) ?? []]) }
        return try await EditStep.run("local", ["prompt": .string(words), "project": EditStep.slim(project), "signals": .object(heard), "brief": brief].compactMapValues { $0 })
    }

    /// 1: the request as a brief
    private func refine(_ words: String) async throws {
        guard now.brief == nil else { return step(.refine, .done) }
        step(.refine, .running)
        do {
            var context = try await EditStep.run("context", ["project": EditStep.slim(project), "assetIds": ids])["context"]?.object ?? [:]
            if now.follows { context["previousBrief"] = brief }
            now.brief = try await stage("refine", ["prompt": .string(words), "context": .object(context), "styleReference": style, "tier": .string(tier)])["brief"]
        } catch {
            try stand(in: .refine, for: error, "AI อ่านคำขอไม่สำเร็จ")
            now.brief = try await local(words, now.follows ? brief : nil)["brief"]
        }
        step(.refine, .done)
    }

    /// 1.5: the footage, two minutes at a time
    private func watch() async throws {
        if understanding != nil { return step(.analyze, .done) }
        struct Window { let file: MediaFile; let start: Double; let end: Double; var key: String { "\(file.id)@\(Int(start))" }; var step: String { "analyze:\(file.id):\(Int(start))" } }
        let all = clips.flatMap { f in Array(stride(from: 0.0, to: max(0.05, f.duration - 0.05), by: 120)).map { Window(file: f, start: $0, end: min(f.duration, $0 + 121.5)) } }
        step(.analyze, .running, 0)
        var failed = false
        do {
            try await withThrowingTaskGroup(of: Void.self) { g in for f in clips where all.contains(where: { $0.file == f && parts[$0.key] == nil && run.job($0.step) == nil }) { g.addTask { _ = try await AIFile.of(f, run: self.run.id, log: self.run) } }; try await g.waitForAll() }
        } catch { try stand(in: .analyze, for: error, "อัปโหลดคลิปไม่สำเร็จ"); failed = true }
        if !failed {
            var done = 0, problems: [String] = []
            try await withThrowingTaskGroup(of: String?.self) { g in
                var rest = all.makeIterator()
                func add() { guard let w = rest.next() else { return }; g.addTask { try await self.look(w.file, w.start, w.end, w.key, w.step) } }
                for _ in 0..<4 { add() }
                while let problem = try await g.next() {
                    done += 1
                    if let problem { problems.append(problem) }
                    step(.analyze, .running, Double(done) / Double(all.count))
                    add()
                }
            }
            if all.allSatisfy({ parts[$0.key] == nil }) { failed = true; fallbacks.append(.analyze); reasons.append("วิเคราะห์วิดีโอไม่สำเร็จทุกช่วง (\(problems.first ?? "ไม่ทราบสาเหตุ"))") }
            else { warnings += problems; try await merge([]) }
        }
        step(.analyze, .done)
    }

    /// nil when the window was read, else the reason
    private func look(_ f: MediaFile, _ start: Double, _ end: Double, _ key: String, _ name: String) async throws -> String? {
        guard parts[key] == nil else { return nil }
        do {
            if let was = try await before(name) { parts[key] = was["analysis"]; run.changed(); return nil }
            let file = try await AIFile.of(f, run: run.id, log: run), quiet = signals[f.id]?.silences(from: start, to: end) ?? []
            parts[key] = try await stage("analyze", ["file": file.json, "assetName": .string(f.name), "start": .number(start), "end": .number(end), "duration": .number(f.duration), "silences": JSONValue(encoding: quiet)?.compact, "brief": now.brief, "fps": .number(f.duration <= 150 ? 1.5 : 1), "tier": .string(tier)], step: name)["analysis"]
            run.changed()
            return nil
        } catch {
            if error.stopsCut { throw error }
            return "วิเคราะห์ \(f.name) ช่วง \(Int(start))–\(Int(end)) วินาทีไม่สำเร็จ: \(error.thai ?? "")"
        }
    }

    /// the windows as one reading of each file, with the names the person corrected
    private func merge(_ fixes: [ConfirmProduct]) async throws {
        let assets = clips.map { f -> JSONValue in
            let mine = Array(stride(from: 0.0, to: max(0.05, f.duration - 0.05), by: 120)).map { s -> JSONValue in ["win": ["start": .number(s), "end": .number(min(f.duration, s + 121.5))], "analysis": parts["\(f.id)@\(Int(s))"] ?? .null] }
            return ["assetId": .string(f.id), "assetName": .string(f.name), "duration": .number(f.duration), "signalSilences": JSONValue(encoding: signals[f.id]?.silences ?? []) ?? [], "parts": .list(mine)]
        }
        let a = try await EditStep.run("understanding", ["assets": .list(assets), "productFixes": fixes.isEmpty ? nil : JSONValue(encoding: fixes)].compactMapValues { $0 })
        understanding = a["understanding"]
        if fixes.isEmpty { products = a["products"]?.decoded() ?? [] }
    }

    // MARK: pictures and extra clips

    private func reading(_ ai: Bool) async -> (Error?, Error?) {
        guard ai else { return (nil, nil) }
        async let a = trying { try await self.readPictures() }
        async let b = trying { try await self.readExtras() }
        return await (a, b)
    }
    private func trying(_ work: @escaping () async throws -> Void) async -> Error? { do { try await work(); return nil } catch { return error } }
    private func settle(_ e: (Error?, Error?)) async throws {
        if let a = e.0 { if a.stopsCut { throw a }; warnings.append("อ่านรูปของคุณไม่สำเร็จ จึงวางรูปตามจังหวะคลิปแทน: \(a.thai ?? "")") }
        if let b = e.1 { if b.stopsCut { throw b }; warnings.append("วิเคราะห์คลิปเสริมไม่สำเร็จ จึงวางคลิปรองตามจังหวะคลิปแทน: \(b.thai ?? "")") }
    }

    private func readPictures() async throws {
        let todo = pictures.filter { pictureNotes[$0.id] == nil }
        guard !todo.isEmpty else { return }
        var sent = await PictureWords.encode(todo, side: 1024, quality: 0.82)
        if sent.reduce(0, { $0 + $1.1.count }) > 3_600_000 { sent = await PictureWords.encode(todo, side: 768, quality: 0.72) }
        guard !sent.isEmpty else { return }
        let rows = sent.map { x, data -> JSONValue in .object(["id": .string(x.id), "name": .string(x.file.name), "width": .number(x.file.width), "height": .number(x.file.height), "data": .string(data), "mimeType": "image/jpeg", "userPrompt": PictureWords.note(x)].compactMapValues { $0 }) }
        let a = try await stage("pictures", ["pictures": .list(rows), "about": .string(String(now.prompt.prefix(400))), "tier": .string(tier)])
        for p in a["pictures"]?.list ?? [] {
            guard let id = p["id"]?.string, let x = todo.first(where: { $0.id == id }), var o = p.object else { continue }
            o["id"] = nil; o["read"] = nil
            if let n = PictureWords.note(x) { o["userPrompt"] = n }
            pictureNotes[id] = .object(o)
            remember(id) { $0.picture = JSONValue.object(o).decoded() }
        }
        run.changed()
    }

    private func readExtras() async throws {
        try await withThrowingTaskGroup(of: Void.self) { g in
            for x in extras where extraNotes[x.id] == nil { g.addTask { try await self.readExtra(x) } }
            try await g.waitForAll()
        }
    }
    private func readExtra(_ x: CutOrder.Extra) async throws {
        var was = try await before("overlays:\(x.id)")
        if was == nil { was = try await watch(x) }
        guard var o = was?["overlay"]?.object else { return }
        if let n = PictureWords.note(x) { o["userPrompt"] = n }
        extraNotes[x.id] = .object(o)
        remember(x.id) { $0.overlay = JSONValue.object(o).decoded() }
        run.changed()
    }
    private func watch(_ x: CutOrder.Extra) async throws -> JSONValue {
        let file = try await AIFile.of(x.file, run: run.id, log: run)
        return try await stage("overlays", ["file": file.json, "name": .string(x.file.name), "duration": .number(x.file.duration), "width": .number(x.file.width), "height": .number(x.file.height), "about": .string(String(now.prompt.prefix(400))), "userPrompt": PictureWords.note(x), "tier": .string(tier)], step: "overlays:\(x.id)")
    }
    private func remember(_ id: String, _ change: (inout MediaAsset) -> Void) { if let i = project.assets.firstIndex(where: { $0.id == id }) { change(&project.assets[i]) } }

    private var plannedPictures: JSONValue? { PictureWords.pictures(pictures, pictureNotes) }
    private var plannedExtras: JSONValue? { PictureWords.extras(extras, extraNotes) }

    // MARK: questions

    private func decide(_ words: String, _ dna: StyleDNA?) async throws {
        if now.decided { return step(.clarify, .done) }
        let silent = ((plannedPictures?.list ?? []) + (plannedExtras?.list ?? [])).contains { ($0["userPrompt"]?.string ?? "").isEmpty }
        step(.clarify, .running)
        if let dna, now.prompt.isEmpty, !silent, !now.follows { preferences = .object(dna.preferences()) }
        else if understanding != nil, !preview, !now.follows {
            do { try await question(words, dna) } catch { if error.stopsCut { throw error }; if let dna { preferences = .object(dna.preferences(note: now.prompt)) } }
        } else if let dna, preferences == nil { preferences = .object(dna.preferences(note: now.prompt)) }
        try Task.checkCancellation()
        // no questions, yet the names still need a look before they go on screen
        if !now.named, !products.isEmpty, understanding != nil, !preview, !now.follows { try await take(ask(CutQuestions(.init(), products: products))) }
        now.decided = true
        step(.clarify, .done)
    }

    private func question(_ words: String, _ dna: StyleDNA?) async throws {
        if now.questions == nil {
            let a = try await stage("clarify", ["prompt": .string(words), "brief": now.brief, "understanding": understanding?.compact, "styleReference": style, "askIllustrations": false, "userPictures": plannedPictures, "userOverlays": plannedExtras, "tier": .string(tier)])
            now.questions = a["clarify"] ?? .null
            now.summary = a["assessment"]?["videoInsightSummary"]?.string
            run.changed()
        }
        guard let raw = now.questions, let payload = raw.decoded(ClarifyPayload.self), !payload.questions.isEmpty else { if let dna { preferences = .object(dna.preferences(note: now.prompt)) }; return }
        if now.reply == nil {
            let told = now.summary ?? (understanding?.list ?? []).compactMap { $0["summary"]?.string }.joined(separator: " ")
            let r = try await ask(CutQuestions(payload, summary: told, products: products))
            now.reply = r
            now.typed = ([now.typed] + r.custom.values + [r.note]).joined(separator: "\n")
            try await take(r)
            run.changed()
        }
        guard let r = now.reply else { return }
        do {
            var p = try await stage("synthesize", ["prompt": .string(words), "clarify": raw, "answers": .object(r.answers), "customAnswers": r.custom.isEmpty ? nil : .object(r.custom.mapValues { .string($0) }), "extraNote": r.note.isEmpty ? nil : .string(r.note), "videoSummary": .text(now.summary), "userPictures": plannedPictures, "userOverlays": plannedExtras, "tier": .string(tier)])["preferences"]?.object ?? [:]
            p["illustrations"] = nil
            preferences = .object(p)
        } catch { if error.stopsCut { throw error }; preferences = .object(PlainPreferences.make(payload, r, brief: now.brief)) }
    }

    private func take(_ r: CutQuestions.Reply) async throws { now.named = true; if !r.products.isEmpty { products = r.products; try await merge(r.products) } }

    // MARK: plan, check, build

    private func plan() async throws {
        guard now.draft == nil, now.script == nil else { return step(.plan, .done) }
        step(.plan, .running)
        if understanding != nil {
            do {
                let context = try await EditStep.run("context", ["project": EditStep.slim(project), "assetIds": ids])["context"]
                now.draft = try await stage("plan", ["brief": now.brief, "understanding": understanding?.compact, "project": context, "preferences": preferences, "request": now.follows ? .string(now.prompt) : nil, "styleReference": style, "userPictures": plannedPictures, "userOverlays": plannedExtras, "tier": .string(tier)])["script"]
            } catch { try stand(in: .plan, for: error, "AI วางแผนไม่สำเร็จ") }
        }
        if now.draft == nil {
            if !fallbacks.contains(.plan) { fallbacks.append(.plan) }
            now.script = try await local(now.prompt, now.brief)["script"]
        }
        step(.plan, .done)
    }

    private func check(_ script: JSONValue) async throws -> JSONValue {
        let words = { (l: [CutOrder.Extra]) -> JSONValue? in l.isEmpty ? nil : .list(l.map { .object(["id": .string($0.id), "userPrompt": PictureWords.note($0)].compactMapValues { $0 }) }) }
        return try await EditStep.run("check", ["project": EditStep.slim(project), "script": script, "understanding": understanding ?? .null, "brief": now.brief, "preferences": preferences, "pictures": plannedPictures == nil ? nil : words(pictures), "overlays": plannedExtras == nil ? nil : words(extras), "tier": .string(tier)].compactMapValues { $0 })
    }
    private func look(over script: JSONValue, _ errors: JSONValue?, step: String = "review") async throws -> JSONValue? {
        try await stage("review", ["brief": now.brief, "understanding": understanding?.compact, "script": script, "preferences": preferences, "errors": errors, "styleReference": style, "userPictures": plannedPictures, "userOverlays": plannedExtras, "tier": .string(tier)], step: step)["script"]
    }

    private func review() async throws {
        guard let draft = now.draft, !now.settled else { return step(.review, .done) }
        step(.review, .running)
        let first = try await check(draft), findings = first["findings"]?.list ?? []
        var script = draft, read = true
        if first["review"]?.bool == false, findings.isEmpty {
            var o = draft.object ?? [:]
            o["review"] = ["issues": [], "fixes": [], "warnings": first["warnings"] ?? []]
            script = .object(o)
        } else {
            do { script = try await look(over: draft, findings.isEmpty ? nil : .list(findings)) ?? draft }
            catch { try stand(in: .review, for: error, "AI ตรวจงานไม่สำเร็จ"); read = false }
        }
        var after = try await check(script)
        // one round of repair for what the timeline cannot run
        if let wrong = after["errors"]?.list, !wrong.isEmpty, read {
            do {
                if let fixed = try await look(over: after["script"] ?? script, .list(wrong), step: "review:repair") { let again = try await check(fixed); if !(again["script"]?["segments"]?.list ?? []).isEmpty { after = again } }
            } catch { if error.stopsCut { throw error } }
        }
        now.script = after["script"] ?? script
        now.settled = true
        step(.review, .done)
    }

    private func compile(_ ai: Bool, _ dna: StyleDNA?) async throws {
        guard let script = now.script, let brief = now.brief else { throw APIError(status: 500, message: "แผนตัดต่อไม่มีช่วงวิดีโอที่ใช้ได้") }
        step(.apply, .running)
        warnings += (script["review"]?["warnings"]?.list ?? []).compactMap(\.string)
        var body: [String: JSONValue?] = [
            "assetIds": ids, "script": script, "understanding": understanding ?? .null, "brief": brief, "style": style, "prompt": .string(String(now.typed.prefix(8000))), "holdCards": .bool(now.follows && holdCards),
            "pictures": pictures.isEmpty ? nil : .list(pictures.map { .object(["id": .string($0.id), "name": .string($0.file.name), "info": pictureNotes[$0.id]].compactMapValues { $0 }) }),
            "overlays": extras.isEmpty ? nil : .list(extras.map { .object(["id": .string($0.id), "name": .string($0.file.name), "duration": .number($0.file.duration), "info": extraNotes[$0.id]].compactMapValues { $0 }) }),
        ]
        var a = JSONValue.null
        // it was changed by hand while the server put the cut together: once more with that, so nothing of it is lost
        for _ in 0..<5 {
            if let p = try await latest() { project = p }
            body["project"] = EditStep.slim(project)
            a = try await EditStep.run("compile", body.compactMapValues { $0 })
            guard let p = try await latest(), p.timeline != project.timeline else { break }
        }
        base = project
        guard let p = a["project"]?.decoded(Project.self), !p.clips.isEmpty else { throw APIError(status: 500, message: "ประกอบคลิปไม่สำเร็จ ลองใหม่อีกครั้ง") }
        project = p
        warnings += (a["warnings"]?.list ?? []).compactMap(\.string)
        var m = Made(summary: a["script"]?["summary"]?.string ?? "", stats: a["stats"]?.decoded() ?? CompileStats(), warnings: warnings, fallbacks: fallbacks, reasons: reasons)
        m.plain = !ai
        made = m
        // a reading that failed is not kept: the next request looks at the footage again
        known = !fallbacks.contains(.analyze)
        self.brief = brief
        holdCards = a["holdCards"]?.bool ?? false
        if ai { API.quietly("POST", "/v1/me/memory/edits", JSONValue.object(["preferences": preferences, "summary": .string(now.prompt.isEmpty ? m.summary : now.prompt)].compactMapValues { $0 })) }
        step(.apply, .done)
    }

    // MARK: changing a cut

    /// Changes only what was asked for. nil: this needs a whole new cut.
    func revise(_ request: String) async throws -> String? {
        await AI.shared.load()
        try run.check()
        step(.revise, .running)
        if !run.begun { API.quietly("POST", "/v1/me/memory/events", JSONValue.object(["kind": "revise", "text": .string(request)])) }
        let timeline = try await EditStep.run("timeline", ["project": EditStep.slim(project), "selection": [], "playhead": 0])["timeline"]
        let r = try await stage("revise", ["request": .string(request), "timeline": timeline, "brief": brief, "tier": .string(tier)])["result"]
        step(.revise, .done)
        guard r?["action"]?.string != "replan", let patches = r?["patches"]?.list, !patches.isEmpty else { return nil }
        let a = try await EditStep.run("apply", ["project": EditStep.slim(project), "patches": .list(patches)])
        guard let p = a["project"]?.decoded(Project.self) else { throw APIError(status: 500, message: "แก้คลิปไม่สำเร็จ ลองใหม่อีกครั้ง") }
        project = p
        made?.warnings = (a["warnings"]?.list ?? []).compactMap(\.string)
        return (a["applied"]?.number ?? 0) > 0 ? r?["reply"]?.string ?? "" : "ไม่มีอะไรถูกแก้ ลองบอกให้ชัดขึ้นว่าอยากแก้ตรงไหน"
    }

    /// where the pictures found by the AI come from
    var credits: [ImageCredit] {
        var seen = Set<String>()
        return project.clips.filter { $0.type == "image" }.compactMap { c in project.assets.first { $0.id == c.assetId }?.credit }.filter { seen.insert($0.title + "|" + $0.creator).inserted }
    }
}
