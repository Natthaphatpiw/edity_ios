import Observation
import SwiftUI

/// What is being drawn and what was drawn. One for the app: a picture that was paid for lands on the shelf even when its screen was left.
@MainActor @Observable
final class ImageDesk {
    static let shared = ImageDesk()
    enum Job: Hashable { case draw, edit, find }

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
    private(set) var started: Date?
    private(set) var working = Job.draw
    var problem: String?
    /// the top-up is asked for; the screen that shows the studio opens it its own way
    var dry = false
    private(set) var kept = true
    /// counts up when a new picture lies on the shelf
    private(set) var arrived = 0

    private var owner: String?
    private var task: Task<Void, Never>?

    var image: ShelfImage? { all.first { $0.id == shown } ?? all.first }
    var busy: Bool { started != nil }
    var editing: Bool { job == .edit && image != nil }
    var can: AIStatus.Images? { AI.shared.status?.images }
    /// neither AI is set up on the server
    var closed: Bool { AI.shared.status != nil && can?.gemini != true && can?.openai != true }
    var cost: Int? { AI.shared.status?.credits?.typical?.image.map(Int.init) }

    func open() async {
        let id = Session.shared.user?.id ?? ""
        if owner != id { task?.cancel(); started = nil; owner = id; all = ImageShelf.load(id); picked = []; shown = nil; problem = nil }
        await AI.shared.load()
        if can?.gemini != true, can?.openai == true { maker = "openai" }
    }

    // MARK: making

    private struct Answer: Decodable { struct Image: Decodable { var data = ""; var mimeType = ""; var transparent: Bool?; var whiteBackground: Bool?; var credit: ImageCredit?; var enhancedPrompt: String? }; var image: Image }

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
        task?.cancel()
        started = .now; working = what
        let from = what == .edit ? image : nil
        // a change keeps the look of the picture it starts from; a photo has none of its own
        let style = from.flatMap { $0.drawn ? $0.style : nil } ?? style, aspect = from?.aspect ?? aspect, maker = maker, look = look, began = started
        task = Task {
            defer { if started == began { started = nil } }
            do {
                var body: JSONObject
                if what == .find { body = ["mode": "search", "query": .string(words), "look": .string(look)] } else {
                    body = ["mode": "generate", "provider": .string(maker), "prompt": .string(words), "look": .string(Labels.imageStudioStylesLook[style]), "style": .string(style), "aspect": .string(aspect), "enhance": .bool(from == nil)]
                    if let from { guard let s = await PictureWork.source(from.url) else { throw APIError(status: 0, message: "เปิดรูปนี้ไม่ได้ ลองรูปอื่น") }; body["source"] = s }
                }
                let a: Answer = try await API.send("POST", "/v1/ai/image", JSONValue.object(body), timeout: 180)
                try Task.checkCancellation()
                guard let raw = Data(base64Encoded: a.image.data), let r = await PictureWork.prepare(raw, cutout: a.image.whiteBackground == true) else { throw APIError(status: 0, message: "ทำภาพไม่สำเร็จ ลองใหม่อีกครั้ง") }
                var new = ShelfImage(prompt: words, enhanced: a.image.enhancedPrompt, style: what == .find ? "" : style, aspect: aspect, maker: what == .find ? "library" : maker, editedFrom: from?.id, credit: a.image.credit)
                new.transparent = a.image.transparent == true || a.image.whiteBackground == true || (what == .draw && ImageWords.cutouts.contains(style))
                try put(&new, r)
                if what == .edit { change = "" }
                Haptic.done()
                await Session.shared.refresh()
            } catch {
                guard !Task.isCancelled, !(error is CancellationError) else { return }
                fail(error)
            }
        }
    }
    func stop() { task?.cancel(); started = nil }

    private func fail(_ error: Error) {
        Haptic.failed()
        let e = error.api
        if e?.needsSignIn == true { problem = "เข้าสู่ระบบก่อนสร้างภาพด้วย AI"; return }
        if e?.outOfCredits == true {
            problem = AppConfig.shared.digitalSales ? "เครดิตไม่พอสำหรับสร้างภาพ เติมเครดิตแล้วสร้างต่อได้ทันที" : "เครดิตไม่พอสำหรับสร้างภาพ"
            dry = AppConfig.shared.digitalSales
            return
        }
        problem = error.thai
    }

    private func put(_ new: inout ShelfImage, _ r: PictureWork.Ready) throws {
        new.id = MediaFile.newId("img"); new.file = "\(new.id).\(r.ext)"; new.width = r.size.width; new.height = r.size.height
        do { try r.data.write(to: new.url, options: .atomic) } catch { throw APIError(status: 0, message: "เก็บภาพไม่สำเร็จ พื้นที่ในเครื่องอาจเต็ม") }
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

    func remove(_ i: ShelfImage) {
        ImageShelf.drop(i)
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
