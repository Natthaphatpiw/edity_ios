import Observation
import SwiftUI

/// The studio's desk: what is being put together before a cut. One for the app, so clips stay where they are while someone looks elsewhere.
@MainActor @Observable
final class CutDesk {
    static let shared = CutDesk()

    var order = CutOrder()
    /// whose words are in the note: a script, a client's brief
    private(set) var from = ""
    private(set) var memory: CreatorMemory?
    /// what the main button was pressed without
    private(set) var nudge: CutOrder.Missing?
    /// counts up when a picker should open by itself
    private(set) var asks = 0

    // MARK: what comes from elsewhere

    func take(_ s: StudioStart) {
        order.mode = s.style == nil ? s.mode : .reference
        if let style = s.style { order.style = style; order.reference = nil }
        if !s.note.isEmpty { order.brief = s.note; from = s.from }
        if !s.clips.isEmpty {
            Task {
                var files: [MediaFile] = []
                for u in s.clips { if let f = try? await MediaFile.measure(u, id: u.deletingPathExtension().lastPathComponent, name: u.lastPathComponent) { files.append(f) } }
                add(clips: files)
            }
        }
        if let id = s.order { Task { await takeOrder(id) } }
    }

    private struct OrderBrief: Decodable { struct Brief: Decodable { var body: String?; var goal: String?; var details: [String: JSONValue]? }; struct Job: Decodable { var id = ""; var title = ""; var deliverables: [String]? }; var order: Job; var brief: Brief? }

    /// the brief of the job this clip is for
    private func takeOrder(_ id: String) async {
        guard Session.shared.signedIn, let a: OrderBrief = try? await API.get("/v1/market/orders/\(id)") else { return }
        let words = a.brief.map { StructuredBrief($0.details).forAI(goal: $0.goal ?? "", body: $0.body ?? "") } ?? (a.order.deliverables ?? []).joined(separator: "\n")
        order.mode = .brief
        order.brief = words.isEmpty ? a.order.title : words
        order.orderId = a.order.id
        from = "บรีฟงาน \"\(a.order.title)\""
    }
    /// the note that came along is not wanted after all
    func dropFrom() { from = ""; order.brief = ""; order.orderId = nil }

    // MARK: files

    func add(clips: [MediaFile]) {
        let room = CutOrder.maxClips - order.clips.count, videos = clips.filter { $0.kind == .video }
        order.clips += videos.prefix(max(0, room))
        videos.dropFirst(max(0, room)).forEach(MediaFile.discard)
        if videos.count > room { Toast.show("ใส่ได้สูงสุด \(CutOrder.maxClips) คลิป", .plain) }
        if !order.clips.isEmpty, nudge == .clips { nudge = nil }
    }
    func remove(clip f: MediaFile) { order.clips.removeAll { $0 == f }; MediaFile.discard(f) }

    func set(reference f: MediaFile?) {
        if let old = order.reference { MediaFile.discard(old) }
        order.reference = f
        if f != nil { order.style = nil; if nudge == .reference { nudge = nil } }
    }
    func set(style s: StyleProfile?) { if s != nil { set(reference: nil); if nudge == .reference { nudge = nil } }; order.style = s }

    /// what was really added, so its notes can be asked for
    func add(pictures: [MediaFile]) async -> [CutOrder.Extra] {
        let images = pictures.filter { $0.kind == .image }, room = CutOrder.maxPictures - order.pictures.count
        var new: [CutOrder.Extra] = []
        for f in images.prefix(max(0, room)) { new.append(.init(file: await f.smaller())) }
        images.dropFirst(max(0, room)).forEach(MediaFile.discard)
        if images.count > room { Toast.show("ใส่ได้สูงสุด \(CutOrder.maxPictures) รูป", .plain) }
        order.pictures += new
        return new
    }
    func add(extras: [MediaFile]) -> [CutOrder.Extra] {
        let videos = extras.filter { $0.kind == .video }, room = CutOrder.maxExtras - order.extras.count
        let new = videos.prefix(max(0, room)).map { CutOrder.Extra(file: $0) }
        videos.dropFirst(max(0, room)).forEach(MediaFile.discard)
        if videos.count > room { Toast.show("ใส่คลิปเสริมได้สูงสุด \(CutOrder.maxExtras) คลิป", .plain) }
        order.extras += new
        return new
    }
    func remove(_ x: CutOrder.Extra) { order.pictures.removeAll { $0.id == x.id }; order.extras.removeAll { $0.id == x.id }; MediaFile.discard(x.file) }
    func note(_ words: [String: String]) {
        for i in order.pictures.indices { if let w = words[order.pictures[i].id] { order.pictures[i].note = w } }
        for i in order.extras.indices { if let w = words[order.extras[i].id] { order.extras[i].note = w } }
    }

    // MARK: going

    /// false: something is missing, and its picker opens
    func ready() -> Bool {
        nudge = order.missing
        guard nudge != nil else { return true }
        asks += 1
        Haptic.failed()
        let mine = asks
        Task { try? await Task.sleep(for: .seconds(2.4)); if mine == asks { nudge = nil } }
        return false
    }

    /// The clips as a plain project for the editor; nothing picked yet opens an empty one. No AI, no credits, no account.
    func byHand() {
        guard !order.clips.isEmpty else { Router.shared.cover = .editor(.blank); return }
        let p = PlainProject.make(order.projectName, aspect: order.aspect, clips: order.clips, bin: (order.pictures + order.extras).map { ($0.file, $0.note) })
        Projects.shared.save(p, cover: nil)
        Cut.shared.reset()
        clear()
        Router.shared.cover = .editor(.project(id: p.id))
    }

    /// an empty desk for the next clip; where it goes and how fine it is cut stay as they were
    func forgetAccount() {
        order = CutOrder()
        memory = nil
        from = ""
        nudge = nil
    }

    func clear() { let o = order; order = CutOrder(); order.mode = o.mode; order.platform = o.platform; order.tier = o.tier; from = ""; nudge = nil }

    // MARK: memory

    func loadMemory() async {
        guard Session.shared.signedIn else { memory = nil; return }
        if let m: CreatorMemory = try? await API.get("/v1/me/memory") { memory = m; if let s = order.style, !m.styles.contains(where: { $0.id == s.id }) { order.style = nil } }
    }
    func useMemory(_ on: Bool) {
        guard let old = memory else { return }
        memory?.enabled = on
        if !on { order.style = nil }
        Task { do { memory = try await API.send("PUT", "/v1/me/memory/enabled", ["enabled": on]) } catch { memory = old; Problem.show(error) } }
    }
    /// a paused memory offers nothing: this cut starts from a blank slate
    var styles: [StyleProfile] { memory?.enabled == true ? memory?.styles ?? [] : [] }
}

extension CreatorMemory {
    /// what Edity noticed in finished clips, in the account page's words
    var noticed: [String] {
        func top(_ tally: [String: Double], _ words: LabelMap) -> String? { tally.max { $0.value < $1.value }.map { words[$0.key] } }
        return [habits.edits > 0 ? "ตัดกับ Edity มาแล้ว \(Int(habits.edits)) คลิป" : nil, habits.avgSfxPct.map { "เสียงเอฟเฟกต์เฉลี่ย \(Int($0.rounded()))%" }, top(habits.captionModes, Labels.captionMode).map { "ซับ: \($0)" }, top(habits.musicModes, Labels.musicMode).map { "เพลง: \($0)" }, top(habits.pacing, Labels.pacing).map { "จังหวะ: \($0)" }].compactMap { $0 }
    }
}

extension MediaFile {
    /// A picture no larger than a video needs, as a new file; a small one stays as it is. Transparency is kept.
    func smaller(side: CGFloat = 1600) async -> MediaFile {
        guard kind == .image, max(width, height) > side || bytes > 3_000_000, let i = await frame(at: 0, side: side) else { return self }
        let clear = ![.none, .noneSkipLast, .noneSkipFirst].contains(i.cgImage?.alphaInfo ?? .none)
        guard let d = clear ? i.pngData() : i.jpegData(compressionQuality: 0.9) else { return self }
        let to = MediaFile.folder.appending(path: "\(id).\(clear ? "png" : "jpg")")
        guard (try? d.write(to: to, options: .atomic)) != nil, let f = try? await MediaFile.measure(to, id: id, name: name) else { return self }
        if to != url { try? FileManager.default.removeItem(at: url) }
        return f
    }
}
