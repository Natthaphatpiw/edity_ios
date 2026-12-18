import Foundation
import Observation
import UIKit
import UniformTypeIdentifiers

/// Keeps the projects of this phone in step with the account (`/v1/projects`). Timelines go up by themselves; footage only for a project
/// with `keepFiles`. The rules, shared with the website and the Android app, are in the website's `docs/EDITOR_FORMAT.md`, 7.7. In short:
/// the newer version takes the place of one nobody touched, and work that was made on an older version is kept beside it as a copy.
/// Two timelines are never merged.
@MainActor @Observable
final class ProjectSync {
    /// off: nobody is signed in. offline: the last round did not get through
    enum State { case off, going, done, offline }
    enum Way { case account, device }
    struct Moving: Equatable { var to: Way; var part: Double }

    private(set) var state = State.off
    /// the account's list as it was last read
    private(set) var cloud: [CloudProject] = []
    /// how many the plan keeps; 0 = not known yet
    private(set) var max = 0
    /// projects whose files are on the way
    private(set) var moving: [String: Moving] = [:]
    /// projects whose files wait for Wi-Fi
    private(set) var waiting: Set<String> = []
    /// asset ids whose file is on this phone
    private(set) var here: Set<String> = []

    @ObservationIgnored var account: ProjectAccount
    /// the open editor
    @ObservationIgnored private(set) weak var screen: EditorModel?
    @ObservationIgnored private weak var shelf: Projects?
    @ObservationIgnored private var going: Task<Void, Never>?
    @ObservationIgnored private var again = false
    @ObservationIgnored private var next: Task<Void, Never>?
    @ObservationIgnored private var up: Task<Void, Never>?
    @ObservationIgnored private var upAgain = false
    @ObservationIgnored private var down: (id: String, task: Task<Void, Never>)?

    nonisolated static let tail = " (สำเนาจากเครื่องนี้)"
    nonisolated static let limit = 3_500_000
    private static var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone" }

    init(_ s: Projects) { (shelf, account) = (s, .live(for: s.owner)) }

    /// another account is signed in: what is under way for this one ends
    private struct Over: Error {}
    private var live: Projects? { if let shelf, shelf === Projects.shared, shelf.key != Projects.key(for: nil), account.signedIn() { shelf } else { nil } }
    private func now() throws -> Projects { if let live { return live }; throw Over() }
    /// somebody is signed in, so the projects of this phone are in their account as well
    var on: Bool { live != nil }

    // MARK: when

    /// One round over every project. Asked for while one runs, it runs once more.
    func round() async {
        next?.cancel()
        guard live != nil else { state = .off; return }
        if let going { again = true; return await going.value }
        let t = Task { await run() }
        going = t
        await t.value
    }

    private func run() async {
        state = .going
        do {
            repeat {
                again = false
                try await everything()
            } while again
            state = .done
        } catch {
            // no line, or a server that is busy: everything is safe here, and the next round tries again
            state = live == nil ? .off : .offline
            if Self.isAnother(error) { await account.whoIsIt() }
            if state == .offline { soon(30) }
        }
        going = nil
        look()
        if state == .done { sendFiles(); bringFiles() }
    }

    /// a few seconds after the last change
    func soon(_ seconds: Double = 4) {
        guard live != nil else { return }
        next?.cancel()
        next = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            // a round of its own: the next change must not cut it short
            if !Task.isCancelled { Task { await self?.round() } }
        }
    }

    func lineChanged() { waiting = []; soon(0.5) }

    /// the app is put away: what was made last goes up while the system still lets it
    func away() {
        screen?.saveNow()
        guard let shelf = live, shelf.cards.contains(where: { $0.dirty && $0.stay == nil }) || !shelf.gone.isEmpty else { return }
        let hold = UIApplication.shared.beginBackgroundTask(withName: "projects")
        Task { await round(); UIApplication.shared.endBackgroundTask(hold) }
    }

    func stop() {
        for t in [next, going, up, down?.task] { t?.cancel() }
        (state, cloud, moving, waiting) = (.off, [], [:], [])
    }

    /// an editor shows a project: it is kept up to date, and the files it lacks are brought
    func enter(_ m: EditorModel) {
        screen = m
        look()
        bringFiles()
        soon(0.2)
    }
    func leave(_ m: EditorModel) { if screen === m { screen = nil } }

    /// which files are here may have changed
    func look() { let now = Projects.files(); if now != here { here = now } }

    // MARK: everything

    /// Something is at work on it and needs it as it is; the round after that looks again.
    private func atWork(_ id: String) -> Bool { open(id)?.atWork == true || (Cut.shared.busy && Cut.shared.project?.id == id) }
    /// the editor, when it shows this project
    private func open(_ id: String) -> EditorModel? { screen?.project.id == id ? screen : nil }
    /// about this one project, so the others go on: not the line, not the sign-in, not a busy server
    private static func mild(_ e: Error) -> Bool { e.api.map { (400..<500).contains($0.status) && ![401, 408, 429].contains($0.status) } ?? false && !isAnother(e) }
    /// somebody else is signed in than the one these projects belong to
    private static func isAnother(_ e: Error) -> Bool { e.api?.code == "account" }

    private func everything() async throws {
        for w in try now().gone { do { try await settle(w) } catch where Self.mild(error) {} }
        var items: [CloudProject] = [], cursor: String?, most = 0
        repeat {
            let p = try await account.list(cursor)
            items += p.items.filter { x in !items.contains { $0.id == x.id } }
            (cursor, most) = (p.nextCursor, Int(p.max))
        } while cursor != nil
        screen?.saveNow()
        let shelf = try now()
        // deleted here while the list was on its way
        (cloud, max) = (items.filter { !shelf.isGone($0.id) }, most)
        for id in shelf.cards.sorted(by: { $0.changed > $1.changed }).map(\.id) {
            do { try await one(id) } catch where Self.mild(error) {}
        }
    }

    /// Tells the account about a deletion. Its files go only now, without those that clips of the video library are cut from.
    private func settle(_ w: Projects.Wish) async throws {
        do {
            let r = try await account.delete(w.id, w.version)
            try now().told(gone: w.id, sparing: Set(r.inClips))
            look()
        } catch {
            guard let e = error.api, e.code == "conflict" else { throw error }
            if let newer = e.newer, let mine = w.saveId, mine == newer.saveId {
                // not another device: the answer to our last save got lost
                return try await settle(Projects.Wish(id: w.id, version: Int(newer.version), files: w.files))
            }
            try now().forget(gone: w.id)
            Toast.show("อีกเครื่องหนึ่งทำงานต่อในโปรเจกต์นี้แล้ว จึงยังไม่ลบ", .plain)
            if w.files != nil { try await pull(w.id) }
        }
    }

    private func one(_ id: String) async throws {
        let shelf = try now()
        guard let c = shelf.card(id) else { return }
        let theirs = cloud.first { $0.id == id }
        if let theirs, Int(theirs.version) != c.base {
            // the answer to our last save got lost: the account has it all the same
            if let mine = c.saveId, mine == theirs.saveId { shelf.patch(id) { $0.base = Int(theirs.version) } } else if atWork(id) { return } else if c.dirty { try await split(id, theirs) } else { try await pull(id) }
        } else if theirs == nil, c.base > 0, try await gone(id, c.base) {
            func free(_ s: Projects) -> Bool { s.card(id)?.dirty == false && open(id) == nil && !atWork(id) && s.held.states[id] == nil }
            // it is gone there; asked again for the files that clips of the video library are cut from
            let kept = free(try now()) ? Set(try await account.delete(id, c.base).inClips) : []
            let shelf = try now()
            if free(shelf) { shelf.delete(id, sparing: kept) } else { shelf.patch(id) { $0.base = 0; if $0.dirty { $0.synced = nil } } }
        }
        guard let c = try now().card(id), c.dirty, c.stay != .big, c.stay != .plan || cloud.count < max else { return }
        try await push(id)
    }

    /// asked by its id before anything is taken away: a list can be a moment old
    private func gone(_ id: String, _ have: Int) async throws -> Bool {
        do { _ = try await account.read(id, have); return false } catch { if error.api?.code == "deleted" { return true }; throw error }
    }

    /// Sends what changed. The caller knows the account has no newer version, or it is found out here.
    private func push(_ id: String) async throws {
        let shelf = try now()
        if let c = shelf.card(id), c.cover == nil, let p = shelf.open(id), !p.clips.isEmpty, p.ownFiles.allSatisfy({ Projects.file($0) != nil }), let d = await VideoExport.cover(of: p, side: 480) { shelf.patch(id) { $0.cover = d } }
        guard let c = shelf.card(id), let data = shelf.sendable(id) else { return }
        struct Head: Encodable { let baseVersion: Int, device: String, thumb: String?, keepFiles: Bool, saveId: String }
        let saveId = UUID().uuidString.lowercased()
        let head = try JSONEncoder().encode(Head(baseVersion: c.base, device: Self.device, thumb: ProjectThumb.make(c.cover), keepFiles: c.keepFiles, saveId: saveId))
        let body = Data("{\"data\":".utf8) + data + Data(",".utf8) + head.dropFirst()
        if body.count > Self.limit { return shelf.patch(id) { $0.stay = .big } }
        // written down before it is sent: when the answer gets lost, the next round knows the save by it
        shelf.patch(id) { $0.saveId = saveId }
        do {
            let r = try await account.save(id, body)
            shelf.patch(id) {
                ($0.base, $0.synced, $0.saveId) = (Int(r.project.version), c.changed, nil)
                if $0.changed == c.changed { $0.keepFiles = r.project.keepFiles }
                if $0.stay != .storage { $0.stay = nil }
            }
            note(r.project)
        } catch {
            guard let e = error.api else { throw error }
            if e.status == 409, let newer = e.newer {
                if let last = c.saveId, last == newer.saveId {
                    shelf.patch(id) { $0.base = Int(newer.version) }
                    return try await push(id)
                }
                if atWork(id) { return }
                return try await split(id, newer)
            }
            if e.code == "deleted" {
                // deleted on another device, worked on here since: it is a new project again
                shelf.patch(id) { $0.base = 0 }
                return try await push(id)
            }
            if e.code == "plan" { return shelf.patch(id) { ($0.stay, $0.saveId) = (.plan, nil) } }
            if e.status == 413 { return shelf.patch(id) { ($0.stay, $0.saveId) = (e.code == "storage" ? .storage : .big, nil) } }
            throw error
        }
    }

    /// takes the account's version, when nobody works on the one here
    private func pull(_ id: String) async throws {
        let seen = try now().card(id)?.changed
        let d = try await account.read(id, 0)
        let shelf = try now()
        // what is on screen may be newer than what was saved
        open(id)?.saveNow()
        guard !atWork(id), !shelf.isGone(id), let raw = d.timeline, shelf.take(raw, d.project, seen: seen) else { return }
        note(d.project)
        look()
        guard let m = open(id), let p = shelf.open(id) else { return }
        m.refresh(p)
        m.say("อัปเดตงานล่าสุดจาก\(d.project.device.isEmpty ? "อีกเครื่อง" : " \(d.project.device) ")แล้ว")
        bringFiles()
    }

    /// Both were worked on: the account's keeps its name, the one here goes on as a copy.
    private func split(_ id: String, _ newer: CloudProject) async throws {
        let shelf = try now(), m = open(id)
        m?.saveNow()
        guard let c = shelf.card(id) else { return }
        let new = TimelineOps.id("prj"), name = c.name.replacingOccurrences(of: Self.tail, with: "").cut(90) + Self.tail
        guard shelf.split(id, to: new, name: name) else { return }
        if let m {
            m.become(new, name)
            m.say("\(newer.device.isEmpty ? "อีกเครื่อง" : newer.device) แก้โปรเจกต์นี้ไว้ก่อนแล้ว งานบนหน้าจอนี้จึงเก็บแยกเป็นสำเนา")
        }
        try await pull(id)
        try await push(new)
    }

    private func note(_ p: CloudProject) { if shelf?.isGone(p.id) != true { cloud = [p] + cloud.filter { $0.id != p.id } } }

    // MARK: what the person asks for

    /// A project of this phone, or one that is only in the account, which comes here first.
    func project(_ id: String) async throws -> Project {
        guard let shelf else { throw Over() }
        if shelf.card(id) == nil, live != nil { try await pull(id) }
        guard shelf === Projects.shared, let p = shelf.open(id) else { throw APIError(status: 404, message: "เปิดโปรเจกต์นี้ไม่ได้ ลองอีกครั้ง") }
        return p
    }

    /// A project as it was when a clip was made of it, or when it was handed over with an order. It never takes the place of the stored one:
    /// where that is the same work it opens, and where it is not, this one goes on as a project of its own.
    func snapshot(_ p: Project) async throws -> Project {
        guard let shelf, shelf.card(p.id) != nil || kept(p.id) else { return p }
        let stored = try await project(p.id)
        if stored.isSameWork(as: p) { return stored }
        // opened before, and not changed since: the same one again
        return shelf.cards.lazy.filter { $0.name.hasSuffix(Project.kept) }.compactMap { shelf.open($0.id) }.first { $0.isSameWork(as: p) } ?? p.aside
    }

    /// the account has it, or a save of it may have got there
    func kept(_ id: String) -> Bool { live != nil && (cloud.contains { $0.id == id } || shelf?.card(id).map { $0.base > 0 || $0.saveId != nil } == true) }

    /// from this phone and from the account, so from every other device too
    func delete(_ id: String) {
        guard let shelf else { return }
        if down?.id == id { down?.task.cancel() }
        // a guest has no account, and no library with clips that are cut from the files
        guard shelf.owner != nil else { shelf.delete(id); return look() }
        // written down first: without a line the account hears about it later
        shelf.wish(id, version: cloud.first { $0.id == id }.map { Int($0.version) } ?? 0)
        cloud.removeAll { $0.id == id }
        Task { await round() }
    }

    /// the person put a missing file back; the account may be waiting for it too
    func filled(_ id: String) {
        look()
        if shelf?.card(id)?.keepFiles == true { Task { await round() } }
    }

    /// turns "keep the files too" on or off
    func keepFiles(_ id: String, _ on: Bool) {
        guard let shelf = live else { return }
        shelf.patch(id) { ($0.keepFiles, $0.changed, $0.stay) = (on, .now, $0.stay == .big ? .big : nil) }
        if !on { waiting.remove(id); if moving[id]?.to == .account { up?.cancel() } }
        Task { await round() }
    }

    // MARK: files, after the timelines

    private func sendFiles() {
        if up != nil { upAgain = true; return }
        up = Task {
            repeat {
                upAgain = false
                for c in live?.cards.sorted(by: { $0.changed > $1.changed }) ?? [] where !Task.isCancelled {
                    // what does not get through is tried again with the next round
                    do { try await send(c.id) } catch { if error.api != nil, !Self.mild(error) { break } }
                }
            } while upAgain && !Task.isCancelled
            up = nil
        }
    }

    /// sends the files of a project that the account lacks and this phone has
    private func send(_ id: String) async throws {
        guard let shelf = live, let c = shelf.card(id), c.keepFiles, c.base > 0, let theirs = cloud.first(where: { $0.id == id }), theirs.filesKept < theirs.files else { return }
        let have = c.files.filter(Projects.files().contains)
        guard !have.isEmpty else { return }
        let d = try await account.read(id, c.base)
        let assets = Dictionary(shelf.open(id)?.assets.map { ($0.id, $0) } ?? []) { a, _ in a }
        let files = have.filter { f in !d.files.contains { $0.assetId == f } }.compactMap { f in assets[f].flatMap { a in Projects.file(f).map { (asset: a, url: $0, size: Self.size($0)) } } }
        guard !files.isEmpty else { return note(d.project) }
        guard account.filesMayGo() else { waiting.insert(id); return }
        waiting.remove(id)
        var (room, largest) = try await account.room()
        let all = Swift.max(1, files.reduce(0) { $0 + $1.size })
        var sent = 0.0, stay: Projects.Stay?
        moving[id] = Moving(to: .account, part: 0)
        defer { if moving[id]?.to == .account { moving[id] = nil } }
        for f in files {
            // turned off, deleted, or another account, while the files before this one went up
            guard live === shelf, shelf.card(id)?.keepFiles == true else { return }
            if f.size > room || f.size > largest { stay = .storage; continue }
            let before = sent
            do { try await account.send(f.url, f.asset, shelf.parts) { [weak self] p in if self?.moving[id] != nil { self?.moving[id] = Moving(to: .account, part: (before + f.size * p) / all) } } } catch {
                guard error.api?.status == 413 else { throw error }
                stay = .storage
                continue
            }
            sent += f.size
            room -= f.size
        }
        shelf.patch(id) { if $0.stay == nil || $0.stay == .storage { $0.stay = stay } }
        note(try await account.read(id, c.base).project)
    }

    /// Reads the files of the open project that the account has and this phone does not. It goes on when the editor closes, until another project opens.
    func bringFiles(asked: Bool = false) {
        guard live != nil, let id = screen?.project.id ?? down?.id else { return }
        if let down { if down.id == id { return }; down.task.cancel() }
        let t = Task {
            do { try await bring(id) } catch {
                if !Task.isCancelled, !Self.isAnother(error), asked || error.api?.offline != true, let text = error.thai { open(id)?.say(text, .bad) }
            }
            if !Task.isCancelled, down?.id == id { down = nil }
        }
        down = (id, t)
    }

    private func bring(_ id: String) async throws {
        guard let shelf = live, let c = shelf.card(id), c.base > 0 else { return }
        let here = Projects.files(), lack = c.files.filter { !here.contains($0) }
        guard !lack.isEmpty, let p = shelf.open(id) else { return }
        var d = try await account.read(id, c.base)
        func first(_ f: ProjectFile) -> Double { p.clips.filter { $0.assetId == f.assetId }.map(\.start).min() ?? .infinity }
        let want = d.files.filter { lack.contains($0.assetId) }.sorted { first($0) < first($1) }
        guard !want.isEmpty else { return }
        guard account.filesMayGo() else { waiting.insert(id); return }
        waiting.remove(id)
        let all = Swift.max(1, want.reduce(0) { $0 + $1.bytes })
        var got = 0.0
        moving[id] = Moving(to: .device, part: 0)
        defer { if moving[id]?.to == .device { moving[id] = nil } }
        for f in want {
            let before = got
            let say: @MainActor (Double) -> Void = { [weak self] n in if self?.moving[id] != nil { self?.moving[id] = Moving(to: .device, part: (before + f.bytes * n) / all) } }
            let part: URL
            do { part = try await account.fetch(f, shelf.parts, say) } catch {
                // the link ran out: the account gives a new one
                guard [403, 404, 410].contains(error.api?.status ?? 0) else { throw error }
                d = try await account.read(id, c.base)
                guard let f = d.files.first(where: { $0.assetId == f.assetId }) else { continue }
                part = try await account.fetch(f, shelf.parts, say)
            }
            guard live === shelf else { return }
            let to = MediaFile.folder.appending(path: "\(f.assetId).\(Self.ending(f, p.asset(f.assetId)))")
            try? FileManager.default.removeItem(at: to)
            try FileManager.default.moveItem(at: part, to: to)
            got += f.bytes
            look()
            screen?.found(f.assetId)
        }
    }

    /// Readers of footage go by the ending. The type comes first: a photo named .HEIC is kept as JPEG.
    static func ending(_ f: ProjectFile, _ a: MediaAsset?) -> String {
        let named = URL(filePath: f.name).pathExtension.lowercased()
        func fits(_ t: UTType?) -> Bool { t.map { $0.conforms(to: a?.isImage == true ? .image : a?.isAudio == true ? .audio : .movie) } ?? false }
        let type = UTType(mimeType: f.contentType)
        if let type, fits(type), UTType(filenameExtension: named) == type { return named }
        if let type, fits(type), let e = type.preferredFilenameExtension { return e }
        return fits(UTType(filenameExtension: named)) ? named : a?.isImage == true ? "jpg" : a?.isAudio == true ? "mp3" : "mp4"
    }

    private static func size(_ f: URL) -> Double { Double((try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
}

extension String {
    /// at most so many characters as the website and the server count them, and none cut in half
    func cut(_ n: Int) -> String {
        var s = self
        while s.utf16.count > n { s.removeLast() }
        return s
    }
}
