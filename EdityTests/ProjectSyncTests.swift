import Foundation
import Testing
@testable import Edity

/// The rules of the website's docs/EDITOR_FORMAT.md, 7.7: what happens to a project when this phone and another device both have it.
extension MediaFolder {
@Suite(.serialized) @MainActor
struct ProjectSyncTests {
    /// The account of one person, in memory, answering as `/v1/projects` does.
    private final class Account {
        struct Kept { var view: CloudProject; var data: Data }
        var kept: [String: Kept] = [:]
        var files: [String: ProjectFile] = [:]
        var max = 10, room = 1_000_000.0, largest = 1_000_000.0
        var wifi = true, offline = false
        /// the save arrives, its answer does not
        var losesAnswer = false
        /// ids the server has something against
        var refuses: Set<String> = []
        var calls: [String] = []
        /// runs while a timeline is being read
        var meanwhile: (() -> Void)?

        private func line() throws { if offline { throw APIError(status: 0, message: "ไม่มีเน็ต") } }
        private func view(_ k: Kept) -> CloudProject {
            var v = k.view
            let ids = ((try? JSONDecoder().decode(Project.self, from: k.data))?.ownFiles) ?? []
            (v.files, v.filesKept) = (Double(ids.count), Double(ids.count { files[$0] != nil }))
            return v
        }
        func put(_ id: String, _ data: Data, by device: String, saveId: String = UUID().uuidString, keep: Bool? = nil, thumb: String? = nil) {
            let p = try! JSONDecoder().decode(Project.self, from: data), old = kept[id]?.view
            var v = CloudProject(id: id, name: p.name)
            (v.version, v.device, v.saveId, v.keepFiles, v.thumb) = ((old?.version ?? 0) + 1, device, saveId, keep ?? old?.keepFiles ?? false, thumb ?? old?.thumb)
            v.updatedAt = Date.now.ISO8601Format(.init(includingFractionalSeconds: true))
            kept[id] = Kept(view: v, data: data)
        }
        func put(_ p: Project, by device: String, keep: Bool? = nil) { put(p.id, try! JSONEncoder().encode(p.timeline), by: device, keep: keep) }
        func timeline(_ id: String) -> Project? { kept[id].flatMap { try? JSONDecoder().decode(Project.self, from: $0.data) } }
        func file(_ id: String, bytes: Double = 10) { files[id] = ProjectFile(assetId: id, name: "\(id).HEIC", contentType: "image/jpeg", bytes: bytes, url: "https://files.test/\(id)") }

        var side: ProjectAccount {
            ProjectAccount(
                signedIn: { true },
                filesMayGo: { self.wifi },
                list: { _ in
                    try self.line(); self.calls.append("list")
                    return CloudProjects(max: Double(self.max), items: self.kept.values.map(self.view))
                },
                read: { id, have in
                    try self.line(); self.calls.append("read \(id)")
                    guard let k = self.kept[id] else { throw APIError(status: 404, message: "ลบแล้ว", code: "deleted") }
                    self.meanwhile?(); self.meanwhile = nil
                    return .init(project: self.view(k), timeline: Int(k.view.version) == have ? nil : k.data, files: self.timeline(id)!.ownFiles.compactMap { self.files[$0] })
                },
                save: { id, body in
                    try self.line(); self.calls.append("save \(id)")
                    if self.refuses.contains(id) { throw APIError(status: 400, message: "รูปแบบโปรเจกต์ไม่ถูกต้อง") }
                    let o = try JSONSerialization.jsonObject(with: body) as! [String: Any], base = o["baseVersion"] as! Int, saveId = o["saveId"] as! String
                    let data = try JSONSerialization.data(withJSONObject: o["data"]!)
                    if let k = self.kept[id] {
                        if k.view.saveId != saveId, Int(k.view.version) != base { throw APIError(status: 409, message: "มีรุ่นที่ใหม่กว่า", code: "conflict", newer: self.view(k)) }
                    } else {
                        if base > 0 { throw APIError(status: 404, message: "ลบแล้ว", code: "deleted") }
                        if self.kept.count >= self.max { throw APIError(status: 402, message: "เต็ม", code: "plan") }
                    }
                    self.put(id, data, by: o["device"] as! String, saveId: saveId, keep: o["keepFiles"] as? Bool, thumb: o["thumb"] as? String)
                    if self.losesAnswer { self.losesAnswer = false; throw APIError(status: 0, message: "เน็ตหลุด") }
                    return SavedProject(project: self.view(self.kept[id]!), missing: [])
                },
                delete: { id in try self.line(); self.calls.append("delete \(id)"); self.kept[id] = nil },
                room: { try self.line(); return (self.room, self.largest) },
                send: { _, a, _, say in
                    try self.line(); self.calls.append("send \(a.id)")
                    self.file(a.id); say(1)
                },
                fetch: { f, parts, say in
                    try self.line(); self.calls.append("fetch \(f.assetId)")
                    let to = parts.appending(path: "\(f.assetId).part")
                    try Data("file".utf8).write(to: to); say(1)
                    return to
                }
            )
        }
    }

    private func signedIn(_ test: (Account, Projects) async throws -> Void) async throws {
        let who = UUID().uuidString, prior = Session.shared.user?.id
        Projects.select(who)
        defer {
            Projects.select(prior)
            try? FileManager.default.removeItem(at: URL.applicationSupportDirectory.appending(path: "drafts/\(Projects.key(for: who))"))
        }
        let a = Account(), shelf = Projects.shared
        shelf.sync.account = a.side
        try await test(a, shelf)
    }
    private func until(_ ready: () -> Bool) async throws { for _ in 0..<100 where !ready() { try await Task.sleep(for: .milliseconds(20)) } }

    /// a title over a picture: enough to be worth keeping, and it needs no footage
    private func project(_ id: String = "prj_one", _ name: String = "รีวิวลิป", files: [String] = []) -> Project {
        let main = TimelineTrack(id: "trk", kind: "video", name: "วิดีโอหลัก")
        var p = Project(id: id, name: name, aspectRatio: .n916, fps: 30, background: "#000000", tracks: [main])
        p.assets = files.map { MediaAsset(id: $0, kind: .image, name: "\($0).jpg", width: 4, height: 4, source: "upload") }
        p.clips = files.enumerated().map { i, f in Clip(type: "image", id: "clp_\(f)", trackId: "trk", start: Double(files.count - i) * 2, duration: 2, name: f, assetId: f) } + [Clip(type: "text", id: "clp_t", trackId: "trk", start: 0, duration: 4, name: "ชื่อ")]
        return p
    }
    private func named(_ p: Project, _ name: String) -> Project { var p = p; p.name = name; return p }
    private func longer(_ p: Project, _ d: Double) -> Project { var p = p; p.clips[p.clips.count - 1].duration = d; return p }
    private func lay(_ id: String) throws { try Data("file".utf8).write(to: MediaFile.folder.appending(path: "\(id).jpg")) }

    // MARK: what is kept

    @Test func aNewProjectGoesUpByItself() async throws {
        try await signedIn { a, shelf in
            shelf.save(project())
            #expect(shelf.card("prj_one")?.dirty == true && shelf.card("prj_one")?.base == 0)
            await shelf.sync.round()
            #expect(a.timeline("prj_one")?.name == "รีวิวลิป" && ["iPhone", "iPad"].contains(a.kept["prj_one"]?.view.device))
            let c = try #require(shelf.card("prj_one"))
            #expect(!c.dirty && c.base == 1 && c.saveId == nil && c.stay == nil)
            #expect(shelf.sync.state == .done && shelf.sync.max == 10)
            // nothing new: nothing is sent
            await shelf.sync.round()
            #expect(a.calls.count { $0.hasPrefix("save") } == 1)
        }
    }

    @Test func aGuestsProjectsStayOnThePhone() async throws {
        let prior = Session.shared.user?.id
        Projects.select(nil)
        defer { Projects.select(prior) }
        let a = Account(), guest = Projects.shared, id = "prj_guest_\(UUID().uuidString.prefix(6))"
        guest.sync.account = a.side
        guest.save(project(id))
        await guest.sync.round()
        #expect(guest.sync.state == .off && a.calls.isEmpty)
        #expect(guest.sync.standing(guest.sync.line(try #require(guest.card(id)))).text == "อยู่ในเครื่องนี้")
        try await signedIn { b, shelf in
            await shelf.sync.round()
            #expect(shelf.cards.isEmpty && b.kept.isEmpty)
        }
        Projects.select(nil)
        #expect(Projects.shared.card(id) != nil)
        Projects.shared.delete(id)
    }

    @Test func everyProjectGetsAnIdOfItsOwn() throws {
        #expect(project(Project.fresh).own.id.hasPrefix("prj_") && project(Project.fresh).own.id != Project.fresh)
        #expect(project("prj_one").own.id == "prj_one")
        // one that an older version of the app kept under the id every fresh page has
        let who = UUID().uuidString, home = URL.applicationSupportDirectory.appending(path: "drafts/\(Projects.key(for: who))"), prior = Session.shared.user?.id
        defer { Projects.select(prior); try? FileManager.default.removeItem(at: home) }
        try FileManager.default.createDirectory(at: home.appending(path: "projects"), withIntermediateDirectories: true)
        try JSONEncoder().encode(project(Project.fresh, files: ["ast_a"])).write(to: home.appending(path: "projects/prj_initial.json"))
        try JSONEncoder().encode(project("prj_old", files: ["ast_b"])).write(to: home.appending(path: "projects/prj_old.json"))
        try Data(#"[{"id":"prj_initial","name":"รีวิวลิป","changed":700000000,"duration":4},{"id":"prj_old","name":"เก่า","changed":600000000.25,"duration":4,"cover":"AQ=="}]"#.utf8).write(to: home.appending(path: "projects/index.json"))
        Projects.select(who)
        let shelf = Projects.shared, old = try #require(shelf.card("prj_old"))
        #expect(old.files == ["ast_b"] && old.dirty && old.base == 0 && old.cover == Data([1]) && old.changed == Date(timeIntervalSinceReferenceDate: 600000000.25))
        let moved = try #require(shelf.cards.first { $0.id != "prj_old" })
        #expect(shelf.cards.count == 2 && moved.id != Project.fresh && moved.name == "รีวิวลิป" && shelf.open(moved.id)?.id == moved.id)
    }

    @Test func addressesAndThumbnailsAreNoChange() async throws {
        try await signedIn { a, shelf in
            var p = project(files: ["ast_a"])
            p.assets[0].url = "blob:here"
            shelf.save(p)
            await shelf.sync.round()
            #expect(a.timeline("prj_one")?.assets[0].url == "")
            let c = shelf.card("prj_one")
            p.assets[0].thumbnail = "data:image/jpeg;base64,AA=="
            p.assets[0].gemini = MediaAssetGemini(uri: "files/1", mimeType: "image/jpeg", name: "n", uploadedAt: 1)
            p.assets[0].url = "blob:else"
            shelf.save(p, cover: Data([7]))
            #expect(shelf.card("prj_one")?.changed == c?.changed && shelf.card("prj_one")?.dirty == false)
            // they are written down all the same
            #expect(shelf.open("prj_one")?.assets[0].gemini?.uri == "files/1" && shelf.card("prj_one")?.cover == Data([7]))
            shelf.save(named(p, "ชื่อใหม่"))
            #expect(shelf.card("prj_one")?.dirty == true)
        }
    }

    @Test func whatThisAppCannotReadIsNotLost() async throws {
        try await signedIn { a, shelf in
            var raw = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(project())) as? [String: Any])
            raw["lighting"] = ["warm": 0.3]
            var clips = raw["clips"] as! [[String: Any]]
            clips[0]["glow"] = 4
            raw["clips"] = clips
            a.put("prj_one", try JSONSerialization.data(withJSONObject: raw), by: "เว็บบน Mac")
            let p = try await shelf.sync.project("prj_one")
            shelf.save(named(p, "แก้บนมือถือ"))
            await shelf.sync.round()
            let sent = try #require(JSONSerialization.jsonObject(with: a.kept["prj_one"]!.data) as? [String: Any])
            #expect(sent["name"] as? String == "แก้บนมือถือ" && (sent["lighting"] as? [String: Double]) == ["warm": 0.3])
            #expect((sent["clips"] as? [[String: Any]])?.first?["glow"] as? Int == 4)
        }
    }

    // MARK: the two sides

    @Test func aNewerVersionTakesThePlaceOfOneNobodyTouched() async throws {
        try await signedIn { a, shelf in
            var p = project(files: ["ast_a"])
            p.assets[0].thumbnail = "data:image/jpeg;base64,AA=="
            shelf.save(p)
            await shelf.sync.round()
            a.put(longer(named(p, "จากเว็บ"), 9), by: "เว็บบน Mac")
            await shelf.sync.round()
            let c = try #require(shelf.card("prj_one"))
            #expect(shelf.cards.count == 1 && c.name == "จากเว็บ" && c.duration == 9 && c.base == 2 && !c.dirty)
            // the small picture of the file belongs to this phone
            #expect(shelf.open("prj_one")?.assets[0].thumbnail != nil)
        }
    }

    @Test func theOpenProjectKeepsItsPlayheadAndUndoStartsAgain() async throws {
        try await signedIn { a, shelf in
            let m = EditorModel(project())
            m.keep()
            shelf.sync.enter(m)
            m.commit { self.longer($0, 8) }
            m.seek(3)
            await shelf.sync.round()
            #expect(m.canUndo)
            a.put(named(m.project, "จากเว็บ"), by: "เว็บบน Mac")
            await shelf.sync.round()
            #expect(m.project.name == "จากเว็บ" && m.time == 3 && !m.canUndo && m.project.id == "prj_one")
            #expect(Toast.shared.line?.text == "อัปเดตงานล่าสุดจาก เว็บบน Mac แล้ว")
        }
    }

    @Test func workOnBothSidesIsKeptTwice() async throws {
        try await signedIn { a, shelf in
            shelf.save(project())
            await shelf.sync.round()
            a.put(named(project(), "ของเว็บ"), by: "เว็บบน Mac")
            shelf.save(longer(project(), 7))
            shelf.held.save(HeldCut(run: AIRun.Kept(id: "run_1", projectId: "prj_one")), "prj_one")
            await shelf.sync.round()
            #expect(shelf.cards.count == 2 && shelf.card("prj_one")?.name == "ของเว็บ" && shelf.card("prj_one")?.duration == 4)
            let copy = try #require(shelf.cards.first { $0.id != "prj_one" })
            #expect(copy.name == "รีวิวลิป (สำเนาจากเครื่องนี้)" && copy.duration == 7 && !copy.dirty && copy.base == 1)
            #expect(a.kept.count == 2 && a.timeline(copy.id)?.length == 7 && a.timeline("prj_one")?.name == "ของเว็บ")
            // what was asked of the AI was asked on this phone's version
            #expect(shelf.held.states["prj_one"] == nil && shelf.held.open(copy.id)?.run.projectId == copy.id)
        }
    }

    @Test func theEditorGoesOnWithTheCopy() async throws {
        try await signedIn { a, shelf in
            let m = EditorModel(project("prj_one", String(repeating: "ก้", count: 60) + ProjectSync.tail))
            m.keep()
            shelf.sync.enter(m)
            await shelf.sync.round()
            a.put(named(project(), "ของมือถือ"), by: "iPhone")
            m.commit { self.longer($0, 7) }
            m.seek(2)
            let opened = m.opened
            await shelf.sync.round()
            // one tail, and a name the account takes whole
            #expect(m.project.id != "prj_one" && m.project.name == String(repeating: "ก้", count: 45) + ProjectSync.tail && m.project.name.utf16.count <= 120)
            #expect(m.length == 7 && m.time == 2 && m.canUndo && m.opened == opened)
            m.undo()
            #expect(m.length == 4 && m.project.id != "prj_one")
            m.saveNow()
            #expect(shelf.open("prj_one")?.name == "ของมือถือ" && shelf.open(m.project.id)?.length == 4)
        }
    }

    @Test func anAnswerThatGotLostMakesNoCopy() async throws {
        try await signedIn { a, shelf in
            shelf.save(project())
            a.losesAnswer = true
            await shelf.sync.round()
            let c = try #require(shelf.card("prj_one"))
            #expect(shelf.sync.state == .offline && c.base == 0 && c.dirty && c.saveId == a.kept["prj_one"]?.view.saveId)
            shelf.save(longer(project(), 6))
            await shelf.sync.round()
            #expect(shelf.cards.count == 1 && a.kept.count == 1 && a.timeline("prj_one")?.length == 6)
            #expect(shelf.card("prj_one")?.dirty == false && shelf.card("prj_one")?.base == Int(a.kept["prj_one"]!.view.version))
        }
    }

    @Test func workDoneWhileTheAccountAnswersIsNotOverwritten() async throws {
        try await signedIn { a, shelf in
            shelf.save(project())
            await shelf.sync.round()
            a.put(named(project(), "ของเว็บ"), by: "เว็บบน Mac")
            a.meanwhile = { shelf.save(self.longer(self.project(), 7)) }
            await shelf.sync.round()
            #expect(shelf.cards.count == 2 && shelf.cards.contains { $0.duration == 7 } && shelf.card("prj_one")?.name == "ของเว็บ")
        }
    }

    @Test func aProjectTheAIWorksOnIsLeftAlone() async throws {
        try await signedIn { a, shelf in
            let m = EditorModel(project())
            m.keep()
            shelf.sync.enter(m)
            await shelf.sync.round()
            var helping = true
            m.helping = { helping }
            a.put(named(project(), "ของเว็บ"), by: "เว็บบน Mac")
            await shelf.sync.round()
            #expect(m.project.name == "รีวิวลิป" && shelf.card("prj_one")?.base == 1)
            m.commit { self.longer($0, 7) }
            await shelf.sync.round()
            #expect(m.project.id == "prj_one" && shelf.cards.count == 1 && a.timeline("prj_one")?.name == "ของเว็บ")
            helping = false
            await shelf.sync.round()
            #expect(m.project.id != "prj_one" && m.length == 7 && shelf.cards.count == 2)
        }
    }

    // MARK: deleting

    @Test func deletedElsewhereAndUntouchedHereItGoes() async throws {
        try await signedIn { a, shelf in
            shelf.save(project(files: ["ast_a"]))
            shelf.save(project("prj_two", files: ["ast_b"]))
            try lay("ast_a"); try lay("ast_b")
            await shelf.sync.round()
            a.kept["prj_one"] = nil
            await shelf.sync.round()
            #expect(shelf.cards.map(\.id) == ["prj_two"] && Projects.file("ast_a") == nil && Projects.file("ast_b") != nil)
        }
    }

    @Test func deletedElsewhereWhileOpenOrChangedItStays() async throws {
        try await signedIn { a, shelf in
            let m = EditorModel(project())
            m.keep()
            shelf.sync.enter(m)
            shelf.save(project("prj_two"))
            await shelf.sync.round()
            a.kept = [:]
            shelf.save(longer(project("prj_two"), 6))
            await shelf.sync.round()
            // worked on since: a new project again
            #expect(a.timeline("prj_two")?.length == 6 && shelf.card("prj_two")?.base == 1)
            // on screen: it stays, and goes up with the next change
            #expect(shelf.card("prj_one")?.base == 0 && shelf.card("prj_one")?.dirty == false && a.kept["prj_one"] == nil)
            await shelf.sync.round()
            #expect(a.kept["prj_one"] == nil)
            m.commit { self.longer($0, 5) }
            await shelf.sync.round()
            #expect(a.timeline("prj_one")?.length == 5)
        }
    }

    @Test func aDeletionWithoutALineIsSentLater() async throws {
        try await signedIn { a, shelf in
            shelf.save(project())
            await shelf.sync.round()
            a.offline = true
            shelf.sync.delete("prj_one")
            await shelf.sync.round()
            #expect(shelf.cards.isEmpty && shelf.gone == ["prj_one"] && a.kept.count == 1 && shelf.sync.lines(shelf).isEmpty)
            a.offline = false
            await shelf.sync.round()
            #expect(a.kept.isEmpty && shelf.gone.isEmpty && shelf.cards.isEmpty && shelf.sync.lines(shelf).isEmpty)
        }
    }

    // MARK: no room

    @Test func aFullPlanKeepsTheProjectHere() async throws {
        try await signedIn { a, shelf in
            a.max = 1
            a.put(named(project("prj_web"), "บนเว็บ"), by: "เว็บบน Mac")
            shelf.save(project())
            await shelf.sync.round()
            #expect(shelf.card("prj_one")?.stay == .plan && shelf.card("prj_one")?.dirty == true && shelf.sync.state == .done)
            let tries = a.calls.count { $0 == "save prj_one" }
            await shelf.sync.round()
            #expect(a.calls.count { $0 == "save prj_one" } == tries)
            a.kept["prj_web"] = nil
            await shelf.sync.round()
            #expect(a.kept["prj_one"] != nil && shelf.card("prj_one")?.stay == nil)
        }
    }

    @Test func aTimelineOverTheLimitStaysHere() async throws {
        try await signedIn { a, shelf in
            var p = project()
            p.clips[0].text = String(repeating: "ก", count: 1_200_000)
            shelf.save(p)
            await shelf.sync.round()
            #expect(shelf.card("prj_one")?.stay == .big && a.kept.isEmpty)
            shelf.save(project())
            await shelf.sync.round()
            #expect(shelf.card("prj_one")?.stay == nil && a.kept.count == 1)
        }
    }

    @Test func oneRefusedProjectDoesNotHoldUpTheOthers() async throws {
        try await signedIn { a, shelf in
            shelf.save(project("prj_two"))
            shelf.save(project())
            a.refuses = ["prj_one"]
            await shelf.sync.round()
            #expect(a.kept["prj_two"] != nil && shelf.card("prj_one")?.dirty == true && shelf.sync.state == .done)
        }
    }

    // MARK: files

    @Test func filesGoUpOnlyWhenAsked() async throws {
        try await signedIn { a, shelf in
            shelf.save(project(files: ["ast_a", "ast_b", "ast_lost"]))
            try lay("ast_a"); try lay("ast_b")
            await shelf.sync.round()
            #expect(a.files.isEmpty)
            a.wifi = false
            shelf.sync.keepFiles("prj_one", true)
            try await until { shelf.sync.waiting == ["prj_one"] }
            #expect(a.files.isEmpty && a.kept["prj_one"]?.view.keepFiles == true && shelf.sync.standing(shelf.sync.line(shelf.card("prj_one")!)).text == "รอ Wi-Fi")
            a.wifi = true
            shelf.sync.lineChanged()
            try await until { a.files.count == 2 && shelf.sync.moving.isEmpty }
            #expect(Set(a.files.keys) == ["ast_a", "ast_b"] && shelf.card("prj_one")?.stay == nil)
            // what is there is not sent again
            await shelf.sync.round()
            #expect(a.calls.count { $0.hasPrefix("send") } == 2)
        }
    }

    @Test func noRoomForTheFilesIsSaid() async throws {
        try await signedIn { a, shelf in
            a.room = 5
            shelf.save(project(files: ["ast_a", "ast_b"]))
            try lay("ast_a"); try lay("ast_b")
            await shelf.sync.round()
            shelf.sync.keepFiles("prj_one", true)
            try await until { shelf.card("prj_one")?.stay == .storage }
            #expect(a.files.count == 1 && shelf.card("prj_one")?.dirty == false)
            #expect(shelf.sync.standing(shelf.sync.line(shelf.card("prj_one")!)) == .init(text: "ซิงก์แล้ว แต่พื้นที่ไม่พอเก็บไฟล์", bad: true))
        }
    }

    @Test func aProjectOfAnotherDeviceOpensAtOnceAndItsFilesFollow() async throws {
        try await signedIn { a, shelf in
            // ast_b is used first on the timeline; ast_c never went up
            a.put(project(files: ["ast_a", "ast_b", "ast_c"]), by: "iPhone", keep: true)
            a.file("ast_a"); a.file("ast_b")
            await shelf.sync.round()
            let line = try #require(shelf.sync.lines(shelf).first)
            #expect(shelf.cards.isEmpty && !line.here && shelf.sync.standing(line).text == "ตัดล่าสุดบน iPhone")
            a.wifi = false
            let m = EditorModel(try await shelf.sync.project("prj_one"))
            shelf.sync.enter(m)
            try await until { m.gaps.count == 3 && shelf.sync.waiting == ["prj_one"] }
            #expect(m.gaps.count == 3 && shelf.sync.waiting == ["prj_one"] && !a.calls.contains { $0.hasPrefix("fetch") })
            a.wifi = true
            shelf.sync.lineChanged()
            try await until { m.gaps.count == 1 && shelf.sync.moving.isEmpty }
            #expect(a.calls.filter { $0.hasPrefix("fetch") } == ["fetch ast_b", "fetch ast_a"])
            // under the asset's own id, with the ending of what it really is
            #expect(Projects.file("ast_b")?.pathExtension == "jpeg" && m.gaps.map(\.id) == ["ast_c"])
            let after = try #require(shelf.sync.lines(shelf).first)
            #expect(shelf.sync.standing(after) == .init(text: "ไฟล์ยังไม่ครบ ขาด 1 ไฟล์", bad: true))
            #expect(shelf.card("prj_one")?.dirty == false)
        }
    }

    @Test func aGapTakesOnlyTheSameFile() {
        func file(_ kind: MediaFile.Kind, _ d: Double = 0, _ w: Double = 0, _ h: Double = 0) -> MediaFile { MediaFile(id: "x", url: URL(filePath: "/x"), kind: kind, name: "x", duration: d, width: w, height: h) }
        let clip = MediaAsset(id: "a", kind: .video, duration: 12.04, width: 1080, height: 1920), still = MediaAsset(id: "b", kind: .image, width: 800, height: 600)
        #expect(GapMatch.same(clip, file(.video, 12.5, 720, 1280)) && !GapMatch.same(clip, file(.video, 12.6)) && !GapMatch.same(clip, file(.audio, 12.04)))
        #expect(GapMatch.same(still, file(.image, 0, 800, 600)) && !GapMatch.same(still, file(.image, 0, 600, 800)))
        #expect(GapMatch.refusal(still) == "ไฟล์นี้ไม่ตรงกับที่ใช้ในโปรเจกต์ ของเดิม 800 x 600 พิกเซล" && GapMatch.refusal(clip).hasSuffix("ของเดิม ยาว 12 วินาที"))
    }

    // MARK: words

    @Test func theWordsOfTheList() {
        var p = ProjectLine(id: "a", kept: true, files: 3, filesKept: 3)
        func say(_ s: ProjectSync.State = .done, moving: ProjectSync.Moving? = nil, waiting: Bool = false, max: Int = 10) -> String { ProjectStanding.of(p, s, moving: moving, waiting: waiting, max: max).text }
        #expect(say() == "ซิงก์แล้ว" && say(.off) == "อยู่ในเครื่องนี้")
        #expect(say(moving: .init(to: .account, part: 0.4)) == "กำลังอัปโหลดไฟล์ 40%" && say(moving: .init(to: .device, part: 0.4)) == "กำลังโหลดไฟล์ 40%" && say(waiting: true) == "รอ Wi-Fi")
        p.dirty = true
        #expect(say(.going) == "กำลังซิงก์" && say(.offline) == "อยู่ในเครื่องนี้ รอเชื่อมต่อ")
        p.stay = .plan
        #expect(say() == "อยู่ในเครื่องนี้ บัญชีเก็บครบ 10 โปรเจกต์แล้ว")
        (p.dirty, p.stay) = (false, .storage)
        #expect(say() == "ซิงก์แล้ว แต่พื้นที่ไม่พอเก็บไฟล์")
        (p.stay, p.keepFiles, p.filesKept) = (nil, true, 1)
        #expect(say() == "ซิงก์แล้ว ไฟล์ยังขึ้นไม่ครบ")
        p.gaps = 2
        #expect(say() == "ไฟล์ยังไม่ครบ ขาด 2 ไฟล์")
        (p.here, p.device) = (false, "เว็บบน Mac")
        #expect(say() == "ตัดล่าสุดบน Mac")
    }
}
}
