import Observation
import SwiftUI

/// A template being made from a sentence. One for the app: what the AI drew up stays when the screen is left or the app is closed.
@MainActor @Observable
final class TemplateMaker {
    static let shared = TemplateMaker()
    static let ideas = ["รีวิวลิป 3 เฉด สายน่ารัก จังหวะเร็ว จบด้วยชวนกดตะกร้า", "พาเที่ยวคาเฟ่ 1 ร้าน เปิดด้วยหน้าร้าน ปิดด้วยเมนูเด็ด", "ก่อน-หลังใช้สกินแคร์ 7 วัน เน้นผลลัพธ์", "แกะกล่องแกดเจ็ต โชว์ 3 ฟีเจอร์ ราคาตอนท้าย"]
    /// what comes back for the first idea, by the second each shot starts
    static let sample = [("ฮุก ยิ้มถือลิปทั้ง 3 แท่ง", "“3 สีนี้ ทาแล้วหน้าสว่าง”", "0:00"), ("สวอชสีที่ 1 บนแขน", "ชื่อสีและราคา", "0:02"), ("สวอชสีที่ 2", "ชื่อสี", "0:04"), ("สวอชสีที่ 3", "ชื่อสี", "0:06"), ("ทาจริง เทียบ 3 สี", "“ชอบสีไหน คอมเมนต์เลย”", "0:09"), ("ชี้ตะกร้า", "“กดตะกร้าด้านล่าง”", "0:12")]

    enum Busy { case making, opening, publishing, keeping }
    var idea = ""
    var aspect = "9:16"
    var seconds = 20
    var tweak = ""
    var title = ""
    var desc = ""
    var premium = false
    private(set) var spec: TemplateSpec?
    /// the empty slots drawn as cards
    private(set) var cards: [String] = []
    private var doing: Busy?
    var busy: Busy? { tool.busy ? .making : doing }
    var problem: String?

    var length: Double { spec?.slots.reduce(0) { $0 + $1.duration } ?? 0 }
    private var named: TemplateSpec? {
        guard var s = spec else { return nil }
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines), d = desc.trimmingCharacters(in: .whitespacesAndNewlines)
        if !t.isEmpty { s.title = t }
        if !d.isEmpty { s.description = d }
        return s
    }

    /// what a template is asked for; written down, so it can be asked again after the app was closed
    struct Ask: Codable, Equatable { var words: String, aspect: String, seconds: Int, base: TemplateSpec? }
    let tool = HeldTool<Ask>("template") { try await TemplateMaker.shared.draw($0, $1) }
    /// the template that is here, until it is published, kept or cleared
    private struct Made: Codable { var spec: TemplateSpec, idea: String, aspect: String, seconds: Int, title: String, desc: String, premium: Bool }
    private static let made = "template-made"
    private var home: URL?

    /// the screen opened: what was made before the app was closed is still here, and what was under way goes on
    func open() async {
        if home != ToolShelf.folder {
            // what was typed before signing in comes along; what another account made stays with that account
            if let home, !home.path.contains("/guest/") { empty() }
            home = ToolShelf.folder
            if let m: Made = ToolShelf.read(Self.made) { take(m) }
        }
        await AI.shared.load()
        if tool.open(), let a = tool.ask {
            if a.base != nil { if tweak.isEmpty { tweak = a.words } } else if idea.isEmpty { (idea, aspect, seconds) = (a.words, a.aspect, a.seconds) }
        }
    }
    func keep() { if let now { ToolShelf.write(now, Self.made) } }
    private var now: Made? { spec.map { Made(spec: $0, idea: idea, aspect: aspect, seconds: seconds, title: title, desc: desc, premium: premium) } }
    private func take(_ m: Made) { (idea, aspect, seconds) = (m.idea, m.aspect, m.seconds); show(m.spec); (title, desc, premium) = (m.title, m.desc, m.premium) }

    /// from the idea, or the one that is here with a wish
    func make(again: Bool = false) {
        let base = again ? spec : nil, words = (again ? tweak : idea).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else { problem = again ? "พิมพ์ว่าอยากปรับตรงไหน" : "พิมพ์ไอเดียเทมเพลตก่อน"; Haptic.failed(); return }
        problem = nil
        Router.shared.needAccount { [weak self] in
            guard let self, busy == nil else { return }
            tool.dry = { if AppConfig.shared.digitalSales { Router.shared.sheet = .topUp } }
            tool.begin(Ask(words: words, aspect: aspect, seconds: seconds, base: base))
        }
    }

    private func draw(_ ask: Ask, _ run: AIRun) async throws {
        var body: JSONObject = ["prompt": .string(ask.words), "aspectRatio": .string(ask.aspect), "seconds": .number(Double(ask.seconds))]
        if let base = ask.base { body["base"] = JSONValue(encoding: base) }
        let a = try await AIStage.run("template", body, in: run)
        try Task.checkCancellation()
        guard let s = a["spec"]?.decoded(TemplateSpec.self), !s.slots.isEmpty else { throw APIError(status: 502, message: "วางเทมเพลตไม่สำเร็จ ลองอีกครั้ง") }
        withAnimation(.move) { show(s) }
        tweak = ""
        keep()
    }
    private func show(_ s: TemplateSpec) {
        spec = s; cards = s.slots.enumerated().map { SlotCard.address($0.offset, of: s.slots.count, $0.element.label, $0.element.hint, s.aspectRatio) }
        title = s.title; desc = s.description
    }

    func tryOut() async {
        guard let s = named, busy == nil else { return }
        doing = .opening
        await TemplateUse.open(s, name: s.title, files: [])
        doing = nil
    }

    func publish(_ out: Bool) async {
        guard let s = named, busy == nil else { return }
        doing = out ? .publishing : .keeping
        defer { doing = nil }
        problem = nil
        struct Answer: Decodable { struct One: Decodable { var id: String }; var template: One }
        do {
            let a: Answer = try await API.send("POST", "/v1/templates", JSONValue.object([
                // any price above zero makes it premium; what it costs in credits is the server's
                "spec": JSONValue(encoding: s) ?? .null, "title": .string(s.title), "description": .string(s.description), "price": .number(premium ? 1 : 0), "cover": .string(SpecCover.address(s)), "publish": .bool(out), "fromAI": true,
            ]))
            Haptic.done()
            Toast.show(out ? "เผยแพร่แล้ว" : "เก็บไว้ในเทมเพลตของฉันแล้ว")
            clear()
            Router.shared.back(); Router.shared.go(out ? .template(a.template.id) : .myTemplates)
        } catch { problem = error.thai; Haptic.failed() }
    }
    /// thrown away by hand: it is small enough to be kept in mind until "เลิกทำ" is over
    func wipe() {
        guard let was = now else { return }
        let place = home
        clear()
        Undo.shared.offer("ล้างเทมเพลตแล้ว") { [self] in if home == place, spec == nil { take(was); keep() } } send: {}
    }
    func clear() { ToolShelf.drop(Self.made, home); empty() }
    private func empty() { problem = nil; spec = nil; cards = []; idea = ""; title = ""; desc = ""; tweak = ""; premium = false }
}

/// The cover of a template nobody has filmed yet: its name, its length, and the slots as wide as they are long.
struct SpecCover: View {
    let spec: TemplateSpec
    /// laid out at half size and drawn at twice the scale: 540 px wide, as the web's
    private var tall: CGFloat { spec.aspectRatio.rawValue == "3:4" ? 360 : 480 }
    var body: some View {
        let total = max(1, spec.slots.reduce(0) { $0 + $1.duration }), room = 222 - 3 * CGFloat(spec.slots.count)
        VStack(alignment: .leading, spacing: 6) {
            Text(spec.title).font(.app(.hero, .bold))
            Text("\(spec.slots.count) ช่อง \(Int(total.rounded())) วิ").font(.app(.tiny, .medium)).foregroundStyle(.ink2)
            Spacer(minLength: 0)
            HStack(spacing: 3) {
                ForEach(Array(spec.slots.enumerated()), id: \.offset) { i, s in
                    Rectangle().fill(i % 2 == 1 ? Color.lime : .white).overlay { Rectangle().strokeBorder(.ink.opacity(0.75), lineWidth: 1) }.frame(width: max(7, s.duration / total * room), height: tall * 0.2)
                        .overlay(alignment: .topLeading) { if s.duration / total * room > 15 { Text("\(i + 1)").font(.app(.tiny, .semibold)).padding(4) } }
                }
            }
        }
        .foregroundStyle(.ink).padding(24).padding(.top, 20).padding(.bottom, tall * 0.1).frame(width: 270, height: tall, alignment: .topLeading).background(.skyTint).environment(\.dynamicTypeSize, .large)
    }
    @MainActor static func address(_ s: TemplateSpec) -> String {
        let r = ImageRenderer(content: SpecCover(spec: s))
        r.scale = 2; r.isOpaque = true
        return r.uiImage?.jpegData(compressionQuality: 0.88).map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? ""
    }
}
