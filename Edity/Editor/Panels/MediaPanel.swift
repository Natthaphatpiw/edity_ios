import SwiftUI

/// The files of this project: bring new ones, put one on the timeline, say where a picture should go. As `layer` a file lands over the main clip.
struct MediaPanel: View {
    let model: EditorModel
    let layer: Bool
    @State private var fromPhotos = false
    @State private var fromFiles = false
    @State private var asking: MediaAsset?
    @State private var told = false
    @State private var lost: MediaAsset?

    private var files: [MediaAsset] { model.project.assets.filter { $0.source == "upload" && !(layer && $0.isAudio) } }
    private var onMain: Set<String> { Set(model.project.clips(on: model.project.main.id).filter(\.isVideo).compactMap(\.assetId)) }

    var body: some View {
        ToolPanel(layer ? "ซ้อนคลิป" : "คลิปของฉัน", model) {
            PanelHint(layer ? "เลือกรูปหรือวิดีโอมาวางทับคลิปหลักตรงหัวอ่าน" : "วิดีโอ เสียง หรือรูป แนะนำแนวตั้ง 9:16 ไฟล์อยู่ในเครื่องคุณ")
            HStack(spacing: 8) {
                Button { fromPhotos = true } label: { Text("จากคลังรูป").frame(maxWidth: .infinity) }.buttonStyle(.ink)
                Button { fromFiles = true } label: { Text("จากไฟล์").frame(maxWidth: .infinity) }.buttonStyle(.line)
            }
            if told { Note("บันทึกคำสั่งแล้ว พิมพ์บอกน้อง Edity ว่า “วางรูปที่สั่งไว้ให้หน่อย” แล้ว AI จะวางให้ตามที่บอก") }
            let shown = files, main = onMain
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 10)], spacing: 14) {
                ForEach(shown) { a in file(a, main) }
            }
        }
        .mediaPicker($fromPhotos, kinds: [.video, .image], limit: 20) { model.take($0, onTimeline: false) }
        .mediaPicker($fromFiles, kinds: layer ? [.video, .image] : [.video, .image, .audio], limit: 20, fromFiles: true) { model.take($0, onTimeline: false) }
        .sheet(item: $asking) { a in
            PlacingNote(asset: a) { words in
                model.commit { p in
                    var n = p
                    if let i = n.assets.firstIndex(where: { $0.id == a.id }) { n.assets[i].userPrompt = words.isEmpty ? nil : words }
                    return n
                }
                told = !words.isEmpty
            }
        }
        .background { Color.clear.modifier(FindAgain(model: model, asset: $lost)) }
    }

    private func file(_ a: MediaAsset, _ main: Set<String>) -> some View {
        let gone = model.missing.contains(a.id)
        return VStack(alignment: .leading, spacing: 4) {
            Button {
                if gone { lost = a } else { layer ? model.addLayer(a) : model.add(a) }
            } label: {
                AssetPicture(asset: a).aspectRatio(6 / 5, contentMode: .fit).clipShape(.rect(cornerRadius: 16, style: .continuous))
                    .overlay(alignment: .topTrailing) { Image(systemName: gone ? "questionmark" : "plus").font(.fixed(14, .semibold)).foregroundStyle(.white).frame(width: 30, height: 30).background(.ink, in: .circle).padding(6) }
                    .overlay(alignment: .topLeading) { badge(a, gone).padding(6) }
            }
            .buttonStyle(Press()).accessibilityLabel(gone ? "ไม่พบไฟล์ \(a.name) กดเพื่อเลือกไฟล์นี้อีกครั้ง" : "เพิ่ม \(a.name) ลงไทม์ไลน์")
            .overlay(alignment: .bottomLeading) {
                if !gone, a.isImage || (a.isVideo && !main.contains(a.id)) {
                    Button { asking = a } label: { Image(systemName: "text.bubble").font(.fixed(14, .medium)).foregroundStyle(a.userPrompt == nil ? .ink : .white).frame(width: 32, height: 32).background(a.userPrompt == nil ? .white : .skyDeep, in: .circle).lift().frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }
                        .buttonStyle(Press()).accessibilityLabel(a.userPrompt == nil ? "บอก AI ว่าจะวาง \(a.name) ตรงไหน" : "แก้คำสั่งวาง \(a.name)")
                }
            }
            Text(a.name).font(.app(.tiny)).foregroundStyle(.ink).lineLimit(1)
            if a.duration > 0, !a.isImage { Text(TimeScale.clock(a.duration)).font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2) }
        }
    }

    @ViewBuilder private func badge(_ a: MediaAsset, _ gone: Bool) -> some View {
        if gone { sign("ไม่พบไฟล์") } else if a.isVideo {
            if a.hasAudio == false || model.checks[a.id]?.level == SoundCheck.Level.none { sign("ไม่มีเสียง").accessibilityLabel("ไฟล์ต้นฉบับนี้ไม่มีเสียงหรือเสียงเงียบสนิท กรุณาตรวจสอบไฟล์") } else if model.checks[a.id]?.level == .low { sign("เสียงเบามาก").accessibilityLabel("เสียงต้นฉบับเบาผิดปกติ แนะนำให้ตรวจสอบไฟล์ต้นฉบับ") }
        }
    }

    private func sign(_ text: String) -> some View { Text(text).font(.fixed(12, .medium)).foregroundStyle(.warn).padding(.horizontal, 7).padding(.vertical, 2).background(.warnTint, in: .rect(cornerRadius: 7, style: .continuous)) }
}

/// Where a picture or a second clip should go, in the owner's words: Edity reads it at the next request.
private struct PlacingNote: View {
    let asset: MediaAsset
    let save: (String) -> Void
    @State private var words: String
    @Environment(\.dismiss) private var dismiss
    private static let photo = [("รูปสินค้าใหญ่แล้วย่อเกาะมุม", "ขึ้นใหญ่กลางจอแล้วย่อเกาะมุมค้างไว้ตอนพูดถึงสินค้านี้"), ("ป๊อปกลางจอ", "วางป๊อปกลางจอชั่วครู่"), ("กรอบมุมจอ (PiP)", "วางกรอบมุมจอไม่บังหน้า"), ("ขึ้นเต็มจอชั่วครู่", "ขึ้นเต็มจอชั่วครู่ให้เห็นชัด")]
    private static let clip = [("ซ้อนในเฟรมเดียวกัน (PiP)", "วางซ้อนเป็นกรอบเล็กในเฟรมเดียวกัน"), ("สลับขึ้นเต็มจอ (B-roll)", "สลับขึ้นเต็มจอระหว่างเสียงพูดหลักเดินต่อ"), ("แบ่งครึ่งจอบน-ล่าง", "แบ่งครึ่งจอบน-ล่าง")]

    init(asset: MediaAsset, save: @escaping (String) -> Void) {
        (self.asset, self.save) = (asset, save)
        _words = State(initialValue: asset.userPrompt ?? "")
    }

    private var title: String {
        if asset.userPrompt != nil { return asset.isVideo ? "คำสั่งการวางคลิปรอง" : "คำสั่งการวางรูปภาพ" }
        return asset.isVideo ? "บอกตำแหน่งวางคลิปรองนี้" : "บอกตำแหน่งวางรูปนี้"
    }

    var body: some View {
        Panel(title, "ระบุช่วงเวลาหรือวิธีวางที่อยากได้ ไม่ใส่ก็ได้ กดเสร็จสิ้นหรือข้ามเพื่อให้ AI เลือกช่วงที่เข้ากับคำพูดให้เอง") {
            HStack(spacing: 12) {
                AssetPicture(asset: asset).frame(width: 56, height: 56).clipShape(.rect(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(asset.name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1)
                    Text(asset.isVideo ? "คลิปฟุตเทจรอง (B-roll / ซ้อนจอ)" : "รูปภาพประกอบคลิป").font(.app(.small)).foregroundStyle(.ink2)
                }
            }
            TextInput("คำสั่งเพิ่มเติม ไม่บังคับ", text: $words, prompt: asset.isVideo ? "เช่น แปะเป็นจอเล็กมุมขวาตอนพูดถึงเนื้อครีม หรือ สลับเต็มจอตอนพูดถึงการอาบน้ำ" : "เช่น เอารูปผู้ชายสะอาดนี้ใส่ตอนคลิปพูดถึงผู้ชายสะอาด", lines: 2...5, limit: 300)
            ChipWrap {
                ForEach(asset.isVideo ? Self.clip : Self.photo, id: \.0) { h in
                    Chip(h.0, on: false) {
                        let now = words.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !now.contains(h.1) { words = now.isEmpty ? h.1 : now + " " + h.1 }
                    }
                }
            }
            VStack(spacing: 10) {
                Button(asset.userPrompt == nil ? "เสร็จสิ้น" : "บันทึกคำสั่ง") {
                    save(words.trimmingCharacters(in: .whitespacesAndNewlines))
                    dismiss()
                }
                .buttonStyle(.inkLarge)
                Button(asset.userPrompt == nil ? "ข้าม ให้ AI เลือกช่วงเอง" : "ยกเลิก") { dismiss() }.buttonStyle(.lineLarge)
            }
        }
    }
}

/// The file of an asset is not on this phone: picking it again puts it back under the same id.
struct FindAgain: ViewModifier {
    let model: EditorModel
    @Binding var asset: MediaAsset?
    @State private var wanted: MediaAsset?
    @State private var photos = false
    @State private var files = false

    func body(content: Content) -> some View {
        content
            .confirmationDialog("ไม่พบไฟล์ในเครื่องนี้", isPresented: Binding { asset != nil } set: { if !$0 { asset = nil } }, titleVisibility: .visible, presenting: asset) { a in
                if !a.isAudio { Button("เลือกจากคลังรูป") { wanted = a; photos = true } }
                Button("เลือกจากไฟล์") { wanted = a; files = true }
            } message: { Text("เลือก “\($0.name)” อีกครั้ง แล้วงานที่ตัดไว้จะกลับมาเหมือนเดิม") }
            .mediaPicker($photos, kinds: kinds) { back($0.first) }
            .mediaPicker($files, kinds: kinds, fromFiles: true) { back($0.first) }
    }

    private var kinds: Set<MediaFile.Kind> { wanted?.isAudio == true ? [.audio] : wanted?.isImage == true ? [.image] : [.video] }

    private func back(_ f: MediaFile?) {
        guard let f, let a = wanted else { return }
        wanted = nil
        Task {
            do {
                _ = try await MediaFile.take(f.url, name: a.name, id: a.id, move: true)
                model.found(a.id)
            } catch { Problem.show(error) }
        }
    }
}
