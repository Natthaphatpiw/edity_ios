import SwiftUI

/// A picture for the clip from a few words: found in the free library or drawn by an AI, placed at the playhead.
struct PicturePanel: View {
    let model: EditorModel
    @Bindable var maker: PictureMaker
    /// the editor remembers its own source: picking an AI here must not switch on AI pictures for studio runs
    @AppStorage("editor.image.source") private var saved = "library"
    @State private var look = "photo-cutout"
    @State private var words = ""
    @State private var ai = AI.shared
    @State private var session = Session.shared

    private static let looks = ["photo-cutout", "cartoon", "3d", "flat-icon", "realistic", "painting"]
    private static let sources = [("library", "คลังภาพฟรี"), ("gemini", "Gemini"), ("openai", "OpenAI")]

    private func can(_ id: String) -> Bool { id == "library" || (id == "gemini" ? ai.status?.images?.gemini : ai.status?.images?.openai) == true }
    private var source: String { can(saved) ? saved : "library" }
    private var looks: [String] { source == "library" ? ["realistic", "cartoon"] : Self.looks }
    private var now: String { looks.contains(look) ? look : looks[0] }
    /// the picked picture can be swapped for a new one in its place
    private var picked: Clip? { model.clip.flatMap { $0.isImage && $0.fit == "contain" ? $0 : nil } }
    private var query: String? { picked?.assetId.flatMap { model.project.asset($0)?.credit?.query } }

    var body: some View {
        let drawn = source != "library"
        ToolPanel("ภาพประกอบ", model) {
            // one from last time comes first, the choices below it are for the next one
            if session.signedIn, maker.tool.resumed { state }
            PanelHint("พิมพ์ว่าอยากได้ภาพอะไร ภาพจะวางที่ \(TimeScale.clock(model.time)) แล้วลากย้ายได้")
            TextInput("อยากได้ภาพอะไร", text: $words, prompt: query.map { "เช่น \(Self.short($0, 24))" } ?? "เช่น ขวดน้ำหอมสีชมพู, ดอกกุหลาบ", lines: 2...4, limit: 200)
            let said = onScreen
            if !said.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    PanelHint("คำบนจอตอนนี้")
                    ChipWrap { ForEach(said, id: \.self) { t in Chip(Self.short(t), on: words == t) { words = t } } }
                }
            }
            PanelPart("ใครหาภาพ") {
                Segmented(Self.sources.filter { can($0.0) }, value: Binding { source } set: { saved = $0; maker.trouble = nil })
                PanelHint(drawn ? "AI วาดใหม่ตามคำที่พิมพ์ ใช้โควตา AI ทุกภาพ ราว 10 วินาทีต่อภาพ" : "ภาพถ่ายและภาพวาดที่ใช้ได้ฟรี ไม่ใช้โควตา ภาพจากคลังต้องใส่เครดิตใต้โพสต์")
            }
            PanelPart("แนวภาพ") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 12) { ForEach(looks, id: \.self, content: tile) }
            }
            AINotice(what: "การทำภาพประกอบ")
            if session.signedIn { act(drawn) }
            if let t = maker.trouble { Note(t, .bad) }
            made
            credits
        }
        .task { await ai.load() }
    }

    private func tile(_ l: String) -> some View {
        let on = now == l, plain = l == "cartoon" || l == "flat-icon" ? "cartoon" : "realistic"
        return Button {
            Haptic.pick()
            look = l
        } label: {
            VStack(spacing: 4) {
                Picture("/illustrations/\(source)-\(source == "library" ? plain : l).webp", fit: .fit).aspectRatio(1, contentMode: .fit).background(.n100).clipShape(.rect(cornerRadius: 16, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.ink, lineWidth: on ? 2.5 : 0) }
                Text(Labels.lookNames[l]).font(.app(.tiny, on ? .semibold : .regular)).foregroundStyle(.ink).lineLimit(1).minimumScaleFactor(0.8)
            }
        }
        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder private func act(_ drawn: Bool) -> some View {
        if !maker.tool.resumed { state }
        if !maker.tool.busy {
            Button { make(false) } label: { Text(drawn ? "วาดแล้ววางลงคลิป" : "หาภาพแล้ววางลงคลิป").frame(maxWidth: .infinity) }.buttonStyle(.ink)
            if picked != nil { Button { make(true) } label: { Text("แทนภาพที่เลือกอยู่").frame(maxWidth: .infinity) }.buttonStyle(.line) }
        }
    }

    /// a picture that is being made, or that could not be
    @ViewBuilder private var state: some View {
        if let began = maker.tool.began {
            let drawn = maker.tool.ask?.source != "library", title = maker.tool.resumed ? "ทำภาพที่ค้างไว้ต่อ" : drawn ? "กำลังวาด" : "กำลังหาภาพ"
            HStack(spacing: 10) {
                ProgressView()
                TimelineView(.periodic(from: began, by: 1)) { t in Text("\(title)… \(max(0, Int(t.date.timeIntervalSince(began)))) วิ").font(.app(.small)).monospacedDigit().foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading) }
                Button("ยกเลิก") { maker.tool.giveUp() }.buttonStyle(.lineSmall)
            }
            .padding(.leading, 14).padding(.trailing, 8).frame(minHeight: 52).background(.n100, in: .rect(cornerRadius: 16, style: .continuous))
            if drawn, ai.status?.resume == true { PanelHint("ปิด Editor หรือปิดแอปไปก่อนได้ เปิดงานนี้อีกครั้งแล้วภาพจะวางให้เอง") }
        }
        ToolStopped(tool: maker.tool, asked: \.words)
    }

    private func make(_ swap: Bool) {
        let typed = words.trimmingCharacters(in: .whitespacesAndNewlines), text = typed.isEmpty && swap ? query ?? "" : typed
        guard !text.isEmpty else {
            maker.trouble = "พิมพ์ก่อนว่าอยากได้ภาพอะไร"
            return Haptic.failed()
        }
        maker.trouble = nil
        maker.tool.begin(.init(words: text, look: now, source: source, at: model.time, swap: swap ? picked?.id : nil))
    }

    @ViewBuilder private var made: some View {
        let all = model.project.assets.filter { $0.isImage && $0.credit != nil }.reversed().prefix(18)
        if !all.isEmpty {
            PanelPart("ภาพในงานนี้ กดเพื่อวางที่ \(TimeScale.clock(model.time))") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                    ForEach(all) { a in
                        Button {
                            Haptic.pick()
                            model.addPicture(a, look: a.credit?.look ?? "")
                        } label: {
                            AssetPicture(asset: a).aspectRatio(1, contentMode: .fit).clipShape(.rect(cornerRadius: 16, style: .continuous))
                                .overlay(alignment: .topLeading) { Text(a.credit?.owed == true ? "ฟรี" : "AI").font(.fixed(12, .medium)).foregroundStyle(.white).padding(.horizontal, 7).padding(.vertical, 2).background(.ink.opacity(0.75), in: .rect(cornerRadius: 7, style: .continuous)).padding(6) }
                        }
                        .buttonStyle(Press()).accessibilityLabel("วาง \(a.credit?.query ?? a.name)")
                    }
                }
            }
        }
    }

    @ViewBuilder private var credits: some View {
        let used = Set(model.project.clips.filter(\.isImage).compactMap(\.assetId))
        let lines = model.project.assets.filter { used.contains($0.id) && $0.credit?.owed == true }.compactMap(\.credit?.line).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        if !lines.isEmpty {
            PanelPart("เครดิตภาพจากคลัง", action: "คัดลอก", run: {
                UIPasteboard.general.string = lines.joined(separator: "\n")
                model.say("คัดลอกแล้ว", .good)
            }) {
                PanelHint("วางไว้ใต้โพสต์ ตามเงื่อนไขของผู้ถ่ายภาพ")
                ForEach(lines, id: \.self) { Text($0).font(.app(.small)).foregroundStyle(.n700).textSelection(.enabled) }
            }
        }
    }

    /// words on screen at the playhead, as prompts
    private var onScreen: [String] {
        var out: [String] = []
        for c in model.project.clips where c.isText && model.time >= c.start && model.time < c.end {
            let t = (c.text ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if t.count >= 2, !out.contains(t) { out.append(t) }
        }
        return Array(out.prefix(3))
    }
    private static func short(_ t: String, _ n: Int = 28) -> String { t.count > n ? t.prefix(n - 1) + "…" : t }
}

extension ImageCredit {
    /// from the free library: its credit belongs under the post
    var owed: Bool { source != "gemini" && source != "openai" }
}

/// One picture at a time, from the server to a file of the project. It goes on when the panel closes, and the next time this project
/// opens when the editor or the app was closed.
@MainActor @Observable
final class PictureMaker {
    /// `at`: where the playhead was when it was asked for; `swap`: the picture it takes the place of
    struct Ask: Codable, Equatable { var words: String, look: String, source: String, at: Double, swap: String? }
    private(set) var tool: HeldTool<Ask>
    /// the box was empty
    var trouble: String?
    @ObservationIgnored private let model: EditorModel

    static func slot(_ project: String) -> String { "editor-picture-\(project)" }

    init(_ m: EditorModel) { (model, tool) = (m, Self.tool(m)) }
    private static func tool(_ m: EditorModel) -> HeldTool<Ask> {
        HeldTool(slot(m.project.id), same: { ($0.words, $0.look, $0.source) == ($1.words, $1.look, $1.source) }) { [weak m] in if let m { try await make($0, $1, m) } else { throw CancellationError() } }
    }

    /// the project opened: a picture that was under way on it is put in its place when it is there
    func goOn() { if tool.open() { model.panel = .pictures } }
    /// another project is open now
    func turn() { tool.leave(); tool = Self.tool(model); goOn() }

    private static func make(_ ask: Ask, _ run: AIRun, _ model: EditorModel) async throws {
        let id = "ast_" + run.id.dropFirst(4)
        // it was put in just before the app was closed
        guard model.project.asset(id) == nil else { return }
        let body: JSONObject = ask.source == "library" ? ["mode": "search", "query": .string(ask.words), "look": .string(ask.look)]
            : ["mode": "generate", "provider": .string(ask.source), "prompt": .string(ask.words), "look": .string(ask.look), "aspect": "1:1", "enhance": false]
        let a = try await AIStage.ask("/v1/ai/image", body, in: run, step: "image")["image"]
        try Task.checkCancellation()
        guard let raw = a?["data"]?.string.flatMap({ Data(base64Encoded: $0) }), let r = await PictureWork.prepare(raw, cutout: a?["whiteBackground"]?.bool == true, side: 1024) else { throw APIError(status: 502, message: "ทำภาพไม่สำเร็จ ลองใหม่อีกครั้ง") }
        try Task.checkCancellation()
        do { try r.data.write(to: MediaFile.folder.appending(path: "\(id).\(r.ext)"), options: .atomic) } catch { throw APIError(status: 507, message: "เก็บภาพไม่สำเร็จ พื้นที่ในเครื่องอาจเต็ม") }
        var asset = MediaAsset(id: id, kind: .image, name: String(ask.words.prefix(40)), url: "", duration: 0, width: r.size.width, height: r.size.height, source: "upload")
        asset.credit = a?["credit"]?.decoded()
        asset.credit?.look = ask.look
        if asset.credit?.query == nil { asset.credit?.query = ask.words }
        if let swap = ask.swap, model.project.clip(swap) != nil { model.swapPicture(swap, with: asset) } else { model.addPicture(asset, look: ask.look, at: ask.at) }
        model.saveNow()
    }
}
