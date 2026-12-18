import Foundation
import Observation
import SwiftUI

/// The open project and everything the editor's parts share. Every change goes through `commit` or a gesture, so every change can be undone and is saved.
@MainActor @Observable
final class EditorModel {
    @ObservationIgnored private var shelf = Projects.shared
    private(set) var project: Project
    /// counts the projects that were opened in this room; a copy of the same work is not another one
    private(set) var opened = 0
    var selection: [String] = [] { didSet { if selection != oldValue { follow() } } }
    private(set) var time = 0.0
    private(set) var playing = false

    /// px of the timeline per second
    var pps = 60.0
    var snapping = true
    /// the main row closes up by itself
    var magnet = true
    /// a tap on a clip cuts it there
    var blade = false
    var panel = EditorPanel.timeline
    var tab = ClipTab.basic
    /// the next tap on the picture chooses the colour to key out
    var picking = false
    var safeView: SafeView?
    var clipboard: [Clip] = []
    private(set) var saving = false
    /// several clips are being chosen by tapping
    var choosing = false

    /// loudest moments of each sound, 50 a second, and what was heard in it
    private(set) var peaks: [String: [Float]] = [:]
    private(set) var checks: [String: SoundCheck] = [:]
    /// asset ids whose file is not on this phone
    private(set) var missing: Set<String> = []
    /// the files of the open project that are not on this phone
    var gaps: [MediaAsset] { missing.isEmpty ? [] : project.assets.filter { missing.contains($0.id) } }

    /// the clip is being made into a file
    var exporting = false
    /// น้อง Edity works on it
    @ObservationIgnored var helping: () -> Bool = { false }
    /// the project must stay as it is for now: what another device did to it waits
    var atWork: Bool { isGesturing || exporting || helping() }

    private(set) var past: [Project] = []
    private(set) var future: [Project] = []
    @ObservationIgnored private var base: Project?
    @ObservationIgnored private var sounds: [String: SoundFile] = [:]
    @ObservationIgnored private var asked: Set<String> = []
    @ObservationIgnored private let sound = SoundPlayer()
    @ObservationIgnored private var saver: Task<Void, Never>?
    @ObservationIgnored private var trailing: Task<Void, Never>?
    /// the picture asks to be drawn again
    @ObservationIgnored var redraw: (() -> Void)?
    /// the picture reads these files anew
    @ObservationIgnored var reread: ((Set<String>) -> Void)?

    static let steps = 120

    init(_ p: Project) {
        project = p
        changed(from: nil)
    }

    var length: Double { project.length }
    var canUndo: Bool { !past.isEmpty }
    var canRedo: Bool { !future.isEmpty }
    /// the one picked clip
    var clip: Clip? { selection.count == 1 ? project.clip(selection[0]) : nil }
    var picked: [Clip] { project.clips.filter { selection.contains($0.id) } }
    func say(_ text: String, _ tone: Toast.Tone = .plain) { Toast.show(text, tone) }

    /// the open page of settings belongs to the picked clip
    private func follow() {
        picking = false
        if let c = clip { if !ClipTab.of(c).contains(tab) { tab = ClipTab.of(c)[0] } } else if panel == .clip { panel = .timeline }
        redraw?()
    }

    // MARK: changing

    func commit(select: [String]? = nil, _ edit: (Project) -> Project) {
        endGesture()
        let old = project, new = edit(old)
        if let select { selection = select }
        guard new != old else { return }
        remember(old)
        set(new)
    }

    /// A drag or a slider: everything until `endGesture` is one step of undo.
    func beginGesture() { if base == nil { base = project } }
    var gestureBase: Project { base ?? project }
    var isGesturing: Bool { base != nil }

    func live(_ edit: (Project) -> Project) {
        beginGesture()
        set(edit(project))
    }

    func endGesture() {
        trailing?.cancel()
        guard let old = base else { return }
        base = nil
        if old != project { remember(old) }
    }

    /// Typing or a colour wheel: changes that follow each other closely are one step of undo.
    func trail(_ edit: (Project) -> Project) {
        live(edit)
        trailing?.cancel()
        trailing = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(700))
            if !Task.isCancelled { self?.endGesture() }
        }
    }

    /// Waits for a finger or the typing to rest: what comes from outside does not pull them away from under it.
    func still() async throws { for _ in 0..<200 where isGesturing { try await Task.sleep(for: .milliseconds(100)) } }

    func cancelGesture() {
        guard let old = base else { return }
        base = nil
        set(old)
    }

    /// one clip, as part of a slider's drag or on its own
    func change(_ id: String, live isLive: Bool = false, _ edit: (inout Clip) -> Void) {
        if isLive { live { TimelineOps.change($0, id, edit) } } else { commit { TimelineOps.change($0, id, edit) } }
    }

    private func remember(_ old: Project) {
        past.append(old)
        if past.count > Self.steps { past.removeFirst(past.count - Self.steps) }
        future = []
    }

    func undo() {
        endGesture()
        guard let old = past.popLast() else { return }
        future.append(project)
        step(to: old)
    }

    func redo() {
        guard let next = future.popLast() else { return }
        past.append(project)
        step(to: next)
    }

    /// what was picked and is still there stays picked, so the open page stays open
    private func step(to p: Project) {
        set(p)
        let left = selection.filter { p.clip($0) != nil }
        if left != selection { selection = left }
    }

    /// another project in the same room: nothing of the old one is left
    func open(_ p: Project) {
        pause()
        saveNow()
        // who is signed in may have changed while the room was open
        shelf = Projects.shared
        (selection, past, future, base, time, panel, choosing, blade, picking) = ([], [], [], nil, 0, .timeline, false, false, false)
        (asked, missing) = ([], [])
        set(p)
        opened += 1
        shelf.sync.enter(self)
    }

    /// Another device worked on it: its version takes the place of this one. The playhead stays, and undo starts again.
    /// `asStep`: it was made from this very one on this phone, so undo leads back to it.
    func refresh(_ p: Project, asStep: Bool = false) {
        saver?.cancel()
        let old = project
        (base, saving) = (nil, false)
        if asStep { remember(old) } else { (past, future) = ([], []) }
        project = p
        selection = selection.filter { p.clip($0) != nil }
        changed(from: old)
        if time > length { seek(length) }
        redraw?()
    }

    /// The same work goes on as a project of its own: nothing on screen moves, and undo still works.
    func become(_ id: String, _ name: String) {
        func copy(_ p: Project) -> Project { var p = p; (p.id, p.name) = (id, name); return p }
        (project, past, future, base) = (copy(project), past.map(copy), future.map(copy), base.map(copy))
    }

    /// the open project was deleted: an empty one takes its place and the old one is not written again
    func forget() {
        saver?.cancel()
        saving = false
        open(TimelineOps.create())
        saver?.cancel()
        saving = false
    }

    /// The name is not a step of undo, as on the website.
    func rename(_ name: String) {
        var p = project
        p.name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        if !p.name.isEmpty { set(p) }
    }

    private func set(_ p: Project) {
        let old = project
        guard p != old else { return }
        project = p
        changed(from: old)
        let end = length
        if time > end { seek(end) }
        saving = true
        saver?.cancel()
        saver = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            if !Task.isCancelled { self?.saveNow() }
        }
        redraw?()
    }

    // MARK: saving

    /// false while nothing has been put in: such a project is not kept, so the bar must not say it was saved
    var kept: Bool { !project.clips.isEmpty || !project.assets.isEmpty || shelf.cards.contains { $0.id == project.id } }

    func saveNow() {
        saver?.cancel()
        saver = nil
        guard saving else { return }
        saving = false
        // a project nothing was put into does not join the list
        if project.clips.isEmpty, project.assets.isEmpty, !shelf.cards.contains(where: { $0.id == project.id }) { return }
        shelf.save(project)
    }

    /// a clip or a template that was just opened joins the list at once, so closing the app right away loses nothing
    func keep() {
        guard !shelf.cards.contains(where: { $0.id == project.id }) else { return }
        saving = true
        saveNow()
    }

    /// on the way out: the list of projects gets a new picture too
    func leave() {
        pause()
        endGesture()
        saving = true
        picture()
    }

    /// saves, with a fresh picture for the lists of projects. One with gaps keeps the picture it came with, or none: black says less than no picture
    func picture() {
        saveNow()
        let p = project
        guard !p.clips.isEmpty, gaps.isEmpty else { return }
        Task { [shelf] in if let cover = await VideoExport.cover(of: p, side: 480), shelf === Projects.shared { shelf.patch(p.id) { $0.cover = cover } } }
    }

    // MARK: sound and media

    private func changed(from old: Project?) {
        if old?.assets != project.assets { look() }
        sound.use(SoundMix(project) { sounds[$0] })
    }

    /// finds the files of new assets, brings the ones with an address, and listens to their sound
    private func look() {
        for a in project.assets where !asked.contains(a.id) {
            asked.insert(a.id)
            Task { [weak self] in
                guard await AssetFiles.fetch(a) else {
                    self?.missing.insert(a.id)
                    return
                }
                self?.missing.remove(a.id)
                self?.redraw?()
                guard !a.isImage, a.hasAudio != false, let url = AssetFiles.url(a) else { return }
                let file = await SoundFile.of(url, id: a.id)
                let check = await Task.detached(priority: .utility) { file.map(SoundCheck.init) }.value
                guard let self, let file else { return }
                self.sounds[a.id] = file
                self.peaks[a.id] = file.peaks
                self.checks[a.id] = check
                self.sound.use(SoundMix(self.project) { self.sounds[$0] })
            }
        }
    }

    /// a file came back under an id the project knows
    func found(_ id: String) {
        asked.remove(id)
        missing.remove(id)
        reread?([id])
        look()
    }

    // MARK: playing

    func seek(_ t: Double) {
        let to = min(max(0, TimeScale.round(t)), length)
        guard to != time else { return }
        time = to
        if playing { sound.play(from: to) }
        redraw?()
    }

    func play() {
        guard !playing, length > 0 else { return }
        if time > length - 0.05 { time = 0 }
        endGesture()
        sound.play(from: time)
        playing = true
        redraw?()
    }

    func pause() {
        guard playing else { return }
        playing = false
        sound.stop()
        time = min(TimeScale.round(time), length)
        redraw?()
    }

    func toggle() { playing ? pause() : play() }

    /// plays the picture without a sound, for as long as a voice is recorded over it
    var quietPlay: Bool {
        get { sound.quiet }
        set { sound.quiet = newValue }
    }

    /// called for every screen refresh while playing
    func tick() {
        guard playing else { return }
        let t = sound.now
        if t >= length {
            time = length
            pause()
        } else { time = t }
    }

    func step(_ frames: Double) {
        pause()
        let fps = project.frameRate
        seek(((time * fps).rounded() + frames) / fps)
    }
}

/// What fills the lower half: the timeline, or a tool in its place.
enum EditorPanel: Hashable {
    case timeline, media, text, captions, sound, filter, size, stickers, effects, transitions, overlay, backdrop, pictures
    /// the settings of the picked clip, and of the project
    case clip, project
    /// Edity's help in words
    case chat
}

/// The inspector's tabs, in the website's order.
enum ClipTab: String, CaseIterable, Identifiable {
    case basic, text, audio, speed, animation, adjust
    var id: String { rawValue }
    var label: String {
        switch self {
        case .basic: "พื้นฐาน"
        case .text: "ข้อความ"
        case .audio: "เสียง"
        case .speed: "ความเร็ว"
        case .animation: "แอนิเมชัน"
        case .adjust: "ปรับสี"
        }
    }

    static func of(_ c: Clip) -> [ClipTab] {
        switch c.type {
        case "video": [.basic, .audio, .speed, .animation, .adjust]
        case "image": [.basic, .animation, .adjust]
        case "text": [.text, .animation]
        case "audio": [.audio, .speed]
        case "sticker": [.basic, .animation]
        default: [.basic]
        }
    }
}

/// Where the buttons and captions of each app lie over a 9:16 clip.
enum SafeView: String, CaseIterable, Identifiable {
    case tiktokCart, tiktok, tiktokAds, reels, shorts
    var id: String { rawValue }
    var area: EditorCatalog.SafeArea {
        switch self {
        case .tiktokCart: EditorCatalog.safeArea("tiktok", "shop")
        case .tiktok: EditorCatalog.safeArea("tiktok", "organic")
        case .tiktokAds: EditorCatalog.safeArea("tiktok", "ads")
        case .reels: EditorCatalog.safeArea("reels", "organic")
        case .shorts: EditorCatalog.safeArea("shorts", "organic")
        }
    }
    var label: String {
        switch self {
        case .tiktokCart: "TikTok มีตะกร้า"
        case .tiktok: "TikTok โพสต์ปกติ"
        case .tiktokAds: "TikTok โฆษณา"
        case .reels: "Instagram Reels"
        case .shorts: "YouTube Shorts"
        }
    }
}
