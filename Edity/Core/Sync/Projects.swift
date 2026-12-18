import Foundation
import CryptoKit
import Observation

/// Editor projects kept on this phone. The media of a project are files in `MediaFile.folder`, found by asset id:
/// `url` in the JSON stays empty for them, so the same JSON opens on the web and in the Android app.
/// `sync` keeps them in step with the account of the person who is signed in.
@MainActor @Observable
final class Projects {
    // Never associate pre-upgrade unscoped files with an arbitrary next login.
    // Old editor instances keep their own store for delayed saves and covers.
    static private(set) var shared = Projects(nil)

    static func key(for owner: String?) -> String {
        guard let owner else { return "guest" }
        return SHA256.hash(data: Data(owner.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func select(_ owner: String?) {
        let next = key(for: owner)
        guard next != shared.key else { return }
        shared.sync.stop()
        MediaFile.select(next)
        shared = Projects(owner)
    }

    /// why a project only lives on this phone: the plan holds no more of them, no room for its files, or it is too large
    enum Stay: String, Codable { case plan, storage, big }

    struct Card: Identifiable, Hashable {
        let id: String
        var name = ""
        /// the last change, made here or taken from the account
        var changed = Date.now
        var duration = 0.0
        var cover: Data?
        /// asset ids of the person's own files
        var files: [String] = []
        /// the account's version this phone has; 0 = the account has none
        var base = 0
        /// `changed` of what the account has. Not the same: there is something to send
        var synced: Date?
        /// a save that is on its way, or whose answer never came
        var saveId: String?
        var keepFiles = false
        var stay: Stay?
        var dirty: Bool { changed != synced }
    }

    /// A deletion the account has not answered yet. The project's files wait with it: clips of the video library may be cut from them.
    struct Wish: Codable, Equatable {
        let id: String
        /// the account's version this phone had; 0 = the account never had it
        var version: Int
        /// a save of this phone that may have got there, see `Card.saveId`
        var saveId: String?
        /// asset ids; nil when the project was only in the account
        var files: [String]?
    }

    /// whose projects these are; nil: a guest's
    let owner: String?
    let key: String
    private(set) var cards: [Card] = []
    private(set) var gone: [Wish] = []
    private let home: URL
    private var folder: URL { home.appending(path: "projects") }
    private var index: URL { folder.appending(path: "index.json") }
    /// what น้อง Edity has not finished, kept beside them
    let held: HeldCuts
    @ObservationIgnored private(set) lazy var sync = ProjectSync(self)

    /// what each timeline was when it was last written: a new cover, or a file that came back, is not a change
    @ObservationIgnored private var marks: [String: Project] = [:]
    /// what this app cannot read in them, see `Unread`
    @ObservationIgnored private var unread: [String: Unread?] = [:]

    private init(_ owner: String?) {
        self.owner = owner
        key = Self.key(for: owner)
        home = URL.applicationSupportDirectory.appending(path: "drafts/\(key)")
        held = HeldCuts(home.appending(path: "held"))
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let list = try? Data(contentsOf: index)
        cards = list.flatMap { try? JSONDecoder().decode([Card].self, from: $0) } ?? []
        gone = (try? JSONDecoder().decode([Wish].self, from: Data(contentsOf: home.appending(path: "gone.json")))) ?? []
        // a list from before projects were synced: it gets the facts that needs, and every project an id of its own
        if let list, !cards.isEmpty, list.range(of: Data("\"files\"".utf8)) == nil {
            for i in cards.indices { cards[i].files = open(cards[i].id)?.ownFiles ?? [] }
            writeIndex()
            if let c = card(Project.fresh) { split(c.id, to: TimelineOps.id("prj"), name: c.name) }
        }
    }

    private func valid(_ id: String) -> Bool {
        !id.isEmpty && id != "index" && !id.contains("/") && !id.contains("\\") && !id.contains("\0")
    }
    private func path(_ id: String) -> URL { folder.appending(path: "\(id).json") }

    var last: Card? { cards.max { $0.changed < $1.changed } }
    func card(_ id: String) -> Card? { cards.first { $0.id == id } }

    func open(_ id: String) -> Project? { guard valid(id) else { return nil }; return (try? Data(contentsOf: path(id))).flatMap { try? JSONDecoder().decode(Project.self, from: $0) } }

    /// A project is written down. What it holds counts as a change of it; a new cover does not.
    func save(_ p: Project, cover: Data? = nil) {
        guard valid(p.id) else { return }
        let old = card(p.id), same = old != nil && (marks[p.id] ?? open(p.id)?.timeline) == p.timeline
        guard write(p) else {
            Toast.show("บันทึกร่างไม่สำเร็จ ตรวจพื้นที่ว่างในเครื่องแล้วลองอีกครั้ง", .bad)
            return
        }
        if same {
            marks[p.id] = p.timeline
            if let cover, cover != old?.cover { patch(p.id) { $0.cover = cover } }
            return
        }
        var c = old ?? Card(id: p.id)
        c.changed = .now
        if let cover { c.cover = cover }
        if c.stay == .big { c.stay = nil }
        put(c, p)
        sync.soon()
    }

    /// What was made from a stored project takes its place, when that one is still as it was then (`from`, see `Project.mark`). Else it is kept beside it.
    /// Answers the project as it is called now.
    func keep(_ p: Project, from: String?, cover: Data? = nil) -> Project {
        sync.screen?.saveNow()
        let now = open(p.id), shown = sync.screen.flatMap { $0.project.id == p.id ? $0 : nil }
        // a finger on it, an export or another request: the editor needs it as it is
        let free = shown?.atWork != true && now?.mark == from
        let mine = now == nil || now?.timeline == p.timeline || free ? p : p.aside
        save(mine, cover: cover)
        // what is on screen is never older than what is kept; one step back is what was there before
        if let shown, mine.id == p.id, let p = open(p.id), shown.project.timeline != p.timeline { shown.refresh(p, asStep: true) }
        return mine
    }

    /// Removes the project from this phone, and every file no other project uses. `kept`: files clips of the video library are cut from.
    func delete(_ id: String, sparing kept: Set<String> = []) {
        guard self === Self.shared, valid(id) else { return }
        let mine = open(id)?.assets.map(\.id) ?? []
        remove(id)
        sweep(mine, sparing: kept)
    }

    /// Removes the project and remembers to tell the account. Its files stay until `told`.
    func wish(_ id: String, version: Int) {
        guard self === Self.shared, valid(id), !isGone(id) else { return }
        let c = card(id)
        gone.append(Wish(id: id, version: c?.base ?? version, saveId: c?.saveId, files: c == nil ? nil : open(id)?.assets.map(\.id) ?? []))
        writeGone()
        remove(id)
    }
    func isGone(_ id: String) -> Bool { gone.contains { $0.id == id } }
    /// the account deleted it, and said which files clips of the video library are cut from
    func told(gone id: String, sparing kept: Set<String>) {
        guard let w = forget(gone: id) else { return }
        sweep(w.files ?? [], sparing: kept)
    }
    /// the wish is taken back, and nothing is removed
    @discardableResult func forget(gone id: String) -> Wish? {
        guard let w = gone.first(where: { $0.id == id }) else { return nil }
        gone.removeAll { $0.id == id }
        writeGone()
        return w
    }

    private func remove(_ id: String) {
        held.discard(id)
        ToolShelf.discard(PictureMaker.slot(id))
        drop(id)
        writeIndex()
    }
    private func sweep(_ files: [String], sparing kept: Set<String>) {
        guard self === Self.shared, !files.isEmpty else { return }
        let others = Set(cards.flatMap { open($0.id)?.assets.map(\.id) ?? [] } + gone.flatMap { $0.files ?? [] }).union(kept)
        for a in Set(files).subtracting(others) where !held.holds(a) { if let f = Self.file(a) { try? FileManager.default.removeItem(at: f) } }
    }

    // MARK: in step with the account

    func patch(_ id: String, _ edit: (inout Card) -> Void) {
        guard let i = cards.firstIndex(where: { $0.id == id }) else { return }
        edit(&cards[i])
        writeIndex()
    }

    /// The account's version takes the place of the one here. Answers false when somebody worked on that one since `seen`.
    func take(_ raw: Data, _ cloud: CloudProject, seen: Date?) -> Bool {
        let had = card(cloud.id)
        guard valid(cloud.id), had?.changed == seen, var p = try? JSONDecoder().decode(Project.self, from: raw), p.id == cloud.id else { return false }
        // pictures of the files and their AI uploads belong to this phone
        let was = open(p.id)
        for i in p.assets.indices { if let a = was?.asset(p.assets[i].id) { (p.assets[i].thumbnail, p.assets[i].gemini) = (a.thumbnail, a.gemini) } }
        let before = unread[p.id]
        unread[p.id] = Unread.parts(of: raw)
        guard write(p) else { unread[p.id] = before; return false }
        var c = had ?? Card(id: p.id)
        let at = Fmt.date(cloud.updatedAt) ?? .now
        (c.base, c.changed, c.synced, c.saveId, c.keepFiles, c.stay) = (Int(cloud.version), at, at, nil, cloud.keepFiles, nil)
        c.cover = cloud.thumb.flatMap(ProjectThumb.read) ?? c.cover
        put(c, p)
        return true
    }

    /// The work of this phone goes on under a new id and name, with what น้อง Edity still does on it. The old id is free for the account's version.
    @discardableResult func split(_ id: String, to new: String, name: String) -> Bool {
        guard var p = open(id), let was = card(id), valid(new) else { return false }
        (p.id, p.name) = (new, name)
        unread[new] = unreadable(id)
        guard write(p) else { return false }
        var c = Card(id: new)
        (c.cover, c.keepFiles) = (was.cover, was.keepFiles)
        held.move(id, to: new)
        ToolShelf.move(PictureMaker.slot(id), to: PictureMaker.slot(new), home.appending(path: "tools"))
        put(c, p)
        drop(id)
        writeIndex()
        return true
    }

    /// the timeline as the account keeps it, with what this app could not read in it
    func sendable(_ id: String) -> Data? { open(id).flatMap { json($0.timeline) } }

    // MARK: files

    private func put(_ card: Card, _ p: Project) {
        var c = card
        (c.name, c.duration, c.files) = (p.name, p.length, p.ownFiles)
        cards.removeAll { $0.id == c.id }
        cards.insert(c, at: 0)
        marks[p.id] = p.timeline
        writeIndex()
    }
    private func drop(_ id: String) {
        cards.removeAll { $0.id == id }
        marks[id] = nil
        unread[id] = nil
        try? FileManager.default.removeItem(at: path(id))
    }

    private func unreadable(_ id: String) -> Unread? {
        if let known = unread[id] { return known }
        let found = (try? Data(contentsOf: path(id))).flatMap(Unread.parts)
        unread[id] = .some(found)
        return found
    }
    private func json(_ p: Project) -> Data? {
        guard let d = try? JSONEncoder().encode(p) else { return nil }
        return unreadable(p.id)?.put(into: d) ?? d
    }

    /// The phone may be locked while a clip is made or a save is on its way, so these are written then too, like the footage itself.
    private static let writing: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
    private func write(_ p: Project) -> Bool { json(p).flatMap { try? $0.write(to: path(p.id), options: Self.writing) } != nil }
    private func writeIndex() {
        do { try JSONEncoder().encode(cards).write(to: index, options: Self.writing) }
        catch { Toast.show("อัปเดตรายการร่างไม่ได้ ตรวจพื้นที่ว่างในเครื่อง", .bad) }
    }
    private func writeGone() { try? JSONEncoder().encode(gone).write(to: home.appending(path: "gone.json"), options: Self.writing) }

    /// files that are not whole yet, outside the folder where whole ones are looked for
    var parts: URL {
        let f = home.appending(path: "parts")
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f
    }

    /// the file behind an asset id, whatever its extension
    nonisolated static func file(_ assetId: String) -> URL? {
        (try? FileManager.default.contentsOfDirectory(at: MediaFile.folder, includingPropertiesForKeys: nil))?.first { $0.deletingPathExtension().lastPathComponent == assetId }
    }
    nonisolated static func bytes(of ids: Set<String>) -> Double {
        ((try? FileManager.default.contentsOfDirectory(at: MediaFile.folder, includingPropertiesForKeys: [.fileSizeKey])) ?? []).filter { ids.contains($0.deletingPathExtension().lastPathComponent) }.reduce(0) { $0 + Double((try? $1.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0) }
    }
    /// every asset whose file is on this phone
    nonisolated static func files() -> Set<String> {
        Set((try? FileManager.default.contentsOfDirectory(at: MediaFile.folder, includingPropertiesForKeys: nil))?.map { $0.deletingPathExtension().lastPathComponent } ?? [])
    }
}

/// A list written by an older version of the app has fewer facts.
extension Projects.Card: Codable {
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        self.init(id: try c.decode(String.self, forKey: .id))
        name = c.loose(.name) ?? ""
        changed = c.loose(.changed) ?? .distantPast
        duration = c.loose(.duration) ?? 0
        cover = c.loose(.cover)
        files = c.loose(.files) ?? []
        base = c.loose(.base) ?? 0
        synced = c.loose(.synced)
        saveId = c.loose(.saveId)
        keepFiles = c.loose(.keepFiles) ?? false
        stay = c.loose(.stay)
    }
}

extension Project {
    /// the id of a page of the website that was just opened: the same everywhere, so a project never keeps it
    nonisolated static let fresh = "prj_initial"
    /// with an id of its own
    var own: Project { var p = self; if p.id.isEmpty || p.id == Self.fresh { p.id = TimelineOps.id("prj") }; return p }

    /// Without what belongs to one device: addresses of the person's files, their small pictures, and what the AI service calls them.
    var timeline: Project {
        var p = self
        for i in p.assets.indices {
            (p.assets[i].thumbnail, p.assets[i].gemini) = (nil, nil)
            if p.assets[i].source == "upload" { p.assets[i].url = "" }
        }
        return p
    }

    /// Tells one timeline from another by a few letters, so that a copy can remember which one it was made from.
    var mark: String {
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return SHA256.hash(data: (try? e.encode(timeline)) ?? Data()).map { String(format: "%02x", $0) }.joined()
    }

    /// the footage a piece of work needs is still in it
    func holds(_ files: [MediaFile]) -> Bool { files.allSatisfy { f in assets.contains { $0.id == f.id } } }

    nonisolated static let kept = " (รุ่นที่บันทึกไว้)"
    /// A copy of a project from somewhere else, as a project of its own beside the stored one.
    var aside: Project { var p = self; (p.id, p.name) = (TimelineOps.id("prj"), Self.named(name, Self.kept)); return p }
    /// a copy says once why it is one
    static func named(_ name: String, _ why: String) -> String {
        var n = name
        while let t = [kept, ProjectSync.tail].first(where: { n.hasSuffix($0) }) { n.removeLast(t.count) }
        return n.cut(90) + why
    }
    /// the same work, whatever the project is called
    func isSameWork(as o: Project) -> Bool { var (a, b) = (timeline, o.timeline); (a.id, a.name) = ("", ""); (b.id, b.name) = ("", ""); return a == b }

    /// asset ids of the person's own files, each once
    var ownFiles: [String] { var seen = Set<String>(); return assets.filter { $0.source == "upload" && seen.insert($0.id).inserted }.map(\.id) }
}
