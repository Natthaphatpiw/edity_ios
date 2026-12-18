import Observation
import SwiftUI

/// What is being drawn and what was drawn. One for the app: a picture that was paid for lands on the shelf even when its screen was left or the app was closed.
@MainActor @Observable
final class ImageDesk {
    static let shared = ImageDesk()
    enum Job: String, Codable, Hashable { case draw, edit, find }

    var job = Job.draw
    var prompt = ""
    var change = ""
    var search = ""
    var style = "mood-scene"
    var aspect = "1:1"
    var maker = "gemini"
    var look = "realistic"
    private(set) var all: [ShelfImage] = []
    /// the one that is shown large
    var shown: String?
    /// ticked to go into a clip
    var picked: Set<String> = []
    var problem: String?
    /// the top-up is asked for; the screen that shows the studio opens it its own way
    var dry = false
    private(set) var kept = true
    /// counts up when a new picture lies on the shelf
    private(set) var arrived = 0

    private var owner: String?

    var image: ShelfImage? { all.first { $0.id == shown } ?? all.first }
    var busy: Bool { tool.busy }
    var editing: Bool { job == .edit && image != nil }
    var can: AIStatus.Images? { AI.shared.status?.images }
    /// neither AI is set up on the server
    var closed: Bool { AI.shared.status != nil && can?.gemini != true && can?.openai != true }
    var cost: Int? { AI.shared.status?.credits?.typical?.image.map(Int.init) }

    func open() async {
        let id = Session.shared.user?.id ?? ""
        if owner != id { owner = id; all = ImageShelf.load(id); picked = []; shown = nil; problem = nil }
        await AI.shared.load()
        if can?.gemini != true, can?.openai == true { maker = "openai" }
        tool.open()
    }

    // MARK: making

    /// what a picture is asked for; written down, so it can be asked again after the app was closed
    struct Ask: Codable, Equatable { var job: Job, words: String, style: String, aspect: String, maker: String, look: String, from: String? }
    let tool = HeldTool<Ask>("picture") { try await ImageDesk.shared.make($0, $1) }

    func go() {
        let what: Job = job == .edit && image == nil ? .draw : job
        let words = (what == .draw ? prompt : what == .edit ? change : search).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else {
            problem = what == .edit ? "บอกก่อนว่าอยากแก้ภาพตรงไหน เช่น เปลี่ยนพื้นหลังเป็นสีขาว" : what == .draw ? "พิมพ์อธิบายภาพที่อยากได้ก่อน เช่น หยดเซรั่มบนกระจกใส" : "พิมพ์ก่อนว่าอยากได้ภาพอะไร"
            Haptic.failed()
            return
        }
        problem = nil
        Router.shared.needAccount { [weak self] in self?.run(what, words) }
    }

    private func run(_ what: Job, _ words: String) {
        let from = what == .edit ? image : nil
        tool.dry = { [weak self] in self?.dry = AppConfig.shared.digitalSales }
        // a change keeps the look of the picture it starts from; a photo has none of its own
        tool.begin(Ask(job: what, words: words, style: from.flatMap { $0.drawn ? $0.style : nil } ?? style, aspect: from?.aspect ?? aspect, maker: maker, look: look, from: from?.id))
    }

    private func make(_ ask: Ask, _ run: AIRun) async throws {
        let id = "img_" + run.id.dropFirst(4)
        // it came back just before the app was closed
        if all.contains(where: { $0.id == id }) { shown = id; return }
        var body: JSONObject
        if ask.job == .find { body = ["mode": "search", "query": .string(ask.words), "look": .string(ask.look)] } else {
            body = ["mode": "generate", "provider": .string(ask.maker), "prompt": .string(ask.words), "look": .string(Labels.imageStudioStylesLook[ask.style]), "style": .string(ask.style), "aspect": .string(ask.aspect), "enhance": .bool(ask.from == nil)]
            if let from = ask.from {
                guard let i = all.first(where: { $0.id == from }), let s = await PictureWork.source(i.url) else { throw APIError(status: 422, message: "เปิดรูปที่จะแก้ไม่ได้ ลองรูปอื่น") }
                body["source"] = s
            }
        }
        let a = try await AIStage.ask("/v1/ai/image", body, in: run, step: "image")["image"]
        try Task.checkCancellation()
        let white = a?["whiteBackground"]?.bool == true
        guard let raw = a?["data"]?.string.flatMap({ Data(base64Encoded: $0) }), let r = await PictureWork.prepare(raw, cutout: white) else { throw APIError(status: 502, message: "ทำภาพไม่สำเร็จ ลองใหม่อีกครั้ง") }
        try Task.checkCancellation()
        let found = ask.job == .find
        var new = ShelfImage(id: id, prompt: ask.words, enhanced: a?["enhancedPrompt"]?.string, style: found ? "" : ask.style, aspect: ask.aspect, maker: found ? "library" : ask.maker, editedFrom: ask.from, credit: a?["credit"]?.decoded())
        new.transparent = a?["transparent"]?.bool == true || white || (ask.job == .draw && ImageWords.cutouts.contains(ask.style))
        try put(&new, r)
        if ask.job == .edit, change.trimmingCharacters(in: .whitespacesAndNewlines) == ask.words { change = "" }
    }

    private func put(_ new: inout ShelfImage, _ r: PictureWork.Ready) throws {
        if new.id.isEmpty { new.id = MediaFile.newId("img") }
        new.file = "\(new.id).\(r.ext)"; new.width = r.size.width; new.height = r.size.height
        do { try r.data.write(to: new.url, options: .atomic) } catch { throw APIError(status: 507, message: "เก็บภาพไม่สำเร็จ พื้นที่ในเครื่องอาจเต็ม") }
        (all, kept) = ImageShelf.save([new] + all, owner ?? "")
        shown = new.id
        picked = picked.filter { id in all.contains { $0.id == id } }.union([new.id])
        arrived += 1
    }

    /// the person's own photo, to be changed or used as it is
    func bring(_ f: MediaFile) async {
        problem = nil
        guard let raw = try? Data(contentsOf: f.url), let r = await PictureWork.prepare(raw, cutout: false) else { problem = "เปิดรูปนี้ไม่ได้ ลองรูปอื่น"; MediaFile.discard(f); return }
        MediaFile.discard(f)
        let ratio = r.size.width / max(1, r.size.height)
        var new = ShelfImage(prompt: (f.name as NSString).deletingPathExtension, style: "editorial-photo", aspect: ImageWords.aspects.min { abs(ImageWords.ratio($0.0) - ratio) < abs(ImageWords.ratio($1.0) - ratio) }?.0 ?? "1:1", maker: "upload")
        do { try put(&new, r); job = .edit } catch { problem = error.thai }
    }

    // MARK: the shelf

    /// off the shelf at once; its file goes when "เลิกทำ" is over
    func remove(_ i: ShelfImage) {
        guard let at = all.firstIndex(where: { $0.id == i.id }) else { return }
        let mine = owner, ticked = picked.contains(i.id)
        Undo.shared.offer("ลบภาพแล้ว") { [self] in
            guard owner == mine else { return }
            all.insert(i, at: min(at, all.count))
            (all, kept) = ImageShelf.save(all, mine ?? "")
            if ticked { picked.insert(i.id) }
            shown = i.id
        } send: { ImageShelf.drop(i) }
        (all, kept) = ImageShelf.save(all.filter { $0.id != i.id }, owner ?? "")
        picked.remove(i.id)
        if shown == i.id { shown = nil }
        if all.isEmpty, job == .edit { job = .draw }
    }
    func flip(_ id: String) { if picked.contains(id) { picked.remove(id) } else { picked.insert(id) } }
    func reuse(_ i: ShelfImage) { job = .draw; prompt = i.prompt; style = i.style; maker = i.maker; aspect = i.aspect }

    /// copies for a clip: the shelf keeps its own
    func files(_ room: Int) async -> [MediaFile] {
        let ticked = all.filter { picked.contains($0.id) }
        var out: [MediaFile] = []
        for i in (ticked.isEmpty ? image.map { [$0] } ?? [] : ticked).prefix(max(0, room)) { if let f = try? await MediaFile.take(i.url, name: "\(i.prompt.prefix(40)).\(i.url.pathExtension)") { out.append(f) } }
        return out
    }
}
