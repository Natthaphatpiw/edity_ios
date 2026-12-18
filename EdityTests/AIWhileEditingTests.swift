import Foundation
import Testing
@testable import Edity

// inside the other suite: it answers in the server's place, so the two must not run at the same time
extension MediaFolder.HeldCutTests {
/// Somebody goes on working on the open project while the AI works on it: nothing they did goes away.
@Suite(.serialized) @MainActor
struct WhileEditing {
    /// Answers the steps of a change and of a cut. `apply` and `compile` make the background white, so it shows whose work is in.
    private final class Server {
        var calls: [String: Int] = [:]
        /// what the hand does while the server is at that step, with how often it was asked
        var during: [String: (Int) -> Void] = [:]
        func answer(_ r: URLRequest) -> (status: Int, json: String)? {
            guard let path = r.url?.path() else { return nil }
            if path == "/v1/ai/status" { return (200, #"{"configured":true,"queue":false,"resume":true}"#) }
            let step = String(path.split(separator: "/").last ?? "")
            calls[step, default: 0] += 1
            defer { during[step]?(calls[step]!) }
            switch step {
            case "timeline": return (200, #"{"timeline":[]}"#)
            case "revise": return (200, #"{"result":{"action":"patch","reply":"เปลี่ยนให้แล้ว","patches":[{"op":"x"}]}}"#)
            case "apply", "compile":
                guard let sent = (try? JSONDecoder().decode(JSONValue.self, from: r.httpBody ?? Data()))?["project"], var p = sent.object else { return (400, "{}") }
                p["background"] = "#ffffff"
                let body = JSONValue.object(["project": .object(p), "applied": 1, "warnings": [], "script": ["summary": "ตัดแล้ว"]])
                return (200, String(decoding: try! JSONEncoder().encode(body), as: UTF8.self))
            default: return (200, "{}")
            }
        }
    }

    /// A clip and a title over it, opened in the editor, and a request on it that was begun before.
    private func room(whole: Bool, _ test: (Server, EditorModel, EditorChat, _ clip: String) async throws -> Void) async throws {
        let who = UUID().uuidString, prior = Session.shared.user?.id
        Projects.select(who)
        let s = Server(), id = "ast_" + UUID().uuidString
        API.stand = { s.answer($0) }
        defer {
            API.stand = nil
            Projects.select(prior)
            try? FileManager.default.removeItem(at: URL.applicationSupportDirectory.appending(path: "drafts/\(Projects.key(for: who))"))
        }
        await AI.shared.load(force: true)
        var clip = MediaFile(id: id, url: MediaFile.folder.appending(path: "\(id).mp4"), kind: .video, name: "รีวิว.mp4")
        (clip.duration, clip.width, clip.height) = (12, 1080, 1920)
        try FileManager.default.createDirectory(at: MediaFile.folder, withIntermediateDirectories: true)
        try Data("clip".utf8).write(to: clip.url)
        var order = CutOrder()
        order.clips = [clip]; order.brief = "ตัดให้กระชับ"
        let work = CutWork(order)
        var p = work.project
        p.clips.append(Clip(type: "text", id: "clp_t", trackId: p.main.id, start: 0, duration: 4, name: "ชื่อ", aiNote: "พาดหัว"))
        work.use(p)
        Projects.shared.save(p)
        var h = HeldCut(run: work.run.kept, words: "พื้นขาว", prompt: "พื้นขาว", whole: whole)
        if whole {
            var k = work.kept
            (k.now.brief, k.now.script, k.now.draft, k.now.settled, k.now.decided, k.understanding) = ([:], [:], [:], true, true, [])
            h.work = k
        }
        Projects.shared.held.save(h, p.id)
        let m = EditorModel(p)
        Projects.shared.sync.enter(m)
        try await test(s, m, EditorChat(m), id)
        Projects.shared.sync.leave(m)
    }
    private func done(_ c: EditorChat) async throws -> EditorChat.Answer {
        for _ in 0..<200 where c.busy || c.messages.isEmpty { try await Task.sleep(for: .milliseconds(30)) }
        return try #require(c.messages.last?.answer)
    }
    private func title(_ m: EditorModel) -> String? { m.project.clips.first { $0.id == "clp_t" }?.text }

    @Test func aSmallChangeIsMadeOnTopOfWhatTheHandDid() async throws {
        try await room(whole: false) { s, m, chat, _ in
            s.during["apply"] = { if $0 == 1 { m.change("clp_t") { $0.text = "แก้เอง" } } }
            chat.goOn(true)
            let a = try await done(chat)
            #expect(a.trouble == nil && a.reply == "เปลี่ยนให้แล้ว" && s.calls["apply"] == 2 && s.calls["revise"] == 1)
            #expect(m.project.background == "#ffffff" && title(m) == "แก้เอง")
            // one step back is the project as the hand left it
            m.undo()
            #expect(m.project.background != "#ffffff" && title(m) == "แก้เอง")
        }
    }

    @Test func aFingerOnTheTimelineIsWaitedFor() async throws {
        try await room(whole: false) { s, m, chat, _ in
            s.during["revise"] = { _ in m.beginGesture(); m.change("clp_t", live: true) { $0.text = "ลากอยู่" } }
            chat.goOn(true)
            for _ in 0..<100 where s.calls["revise"] == nil { try await Task.sleep(for: .milliseconds(20)) }
            try await Task.sleep(for: .milliseconds(400))
            #expect(s.calls["apply"] == nil && m.isGesturing && chat.busy)
            m.endGesture()
            _ = try await done(chat)
            #expect(m.project.background == "#ffffff" && title(m) == "ลากอยู่")
        }
    }

    @Test func aProjectThatNeverRestsIsLeftAlone() async throws {
        try await room(whole: false) { s, m, chat, _ in
            s.during["apply"] = { n in m.change("clp_t") { $0.text = "ครั้งที่ \(n)" } }
            chat.goOn(true)
            let a = try await done(chat)
            #expect(a.trouble?.contains("พักมือ") == true && a.held != nil && s.calls["apply"] == 5)
            #expect(m.project.background != "#ffffff" && title(m) == "ครั้งที่ 5")
        }
    }

    @Test func aWholeCutIsMadeOnTopOfWhatTheHandDid() async throws {
        try await room(whole: true) { s, m, chat, _ in
            s.during["compile"] = { if $0 == 1 { m.change("clp_t") { $0.text = "แก้เอง" } } }
            chat.goOn(true)
            let a = try await done(chat)
            #expect(a.trouble == nil && a.beside == nil && s.calls["compile"] == 2)
            #expect(m.project.background == "#ffffff" && title(m) == "แก้เอง" && Projects.shared.cards.count == 1)
            m.undo()
            #expect(m.project.background != "#ffffff" && title(m) == "แก้เอง")
        }
    }

    @Test func aCutWhoseFootageWasTakenOutIsAProjectOfItsOwn() async throws {
        try await room(whole: true) { s, m, chat, clip in
            s.during["compile"] = { _ in m.commit { p in var p = p; p.assets.removeAll { $0.id == clip }; p.clips.removeAll { $0.assetId == clip }; return p } }
            let id = m.project.id
            chat.goOn(true)
            let a = try await done(chat), other = try #require(a.beside)
            #expect(m.project.id == id && m.project.background != "#ffffff" && m.project.assets.isEmpty)
            #expect(Projects.shared.open(other)?.background == "#ffffff" && Projects.shared.open(other)?.assets.first?.id == clip && Projects.shared.held.states[id] == nil)
            chat.open(beside: other)
            #expect(m.project.id == other)
        }
    }

    @Test func aRequestGoesOnBesideWhenItsFootageIsGone() async throws {
        try await room(whole: true) { s, m, chat, clip in
            let id = m.project.id
            m.commit { p in var p = p; p.assets.removeAll { $0.id == clip }; p.clips.removeAll { $0.assetId == clip }; return p }
            m.saveNow()
            chat.goOn(true)
            // the room shows the project as it was then, and the request waits on that one
            let other = m.project.id
            #expect(other != id && m.project.assets.first?.id == clip && Projects.shared.open(id)?.assets.isEmpty == true)
            #expect(Projects.shared.held.states[id] == nil && Projects.shared.held.states[other] == .going)
            chat.goOn(true)
            let a = try await done(chat)
            #expect(a.trouble == nil && m.project.id == other && m.project.background == "#ffffff" && Projects.shared.open(id)?.background != "#ffffff")
        }
    }

    @Test func anotherProjectOpenedMeanwhileIsNotTouched() async throws {
        try await room(whole: false) { s, m, chat, _ in
            var p = m.project
            (p.id, p.name) = ("prj_other", "อีกโปรเจกต์")
            let first = m.project.id
            s.during["revise"] = { _ in m.open(p) }
            chat.goOn(true)
            for _ in 0..<100 where s.calls["revise"] == nil { try await Task.sleep(for: .milliseconds(20)) }
            try await Task.sleep(for: .milliseconds(300))
            #expect(m.project.id == "prj_other" && m.project.background != "#ffffff" && s.calls["apply"] == nil)
            // and the request waits for the first one to be opened again
            #expect(Projects.shared.held.states[first] == .going)
            chat.leave()
        }
    }
}
}
