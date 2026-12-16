import SwiftUI

/// The 3:4 version of a clip for Lemon8, with its cover picture and the words to post with it.
struct Lemon8Sheet: View {
    static let credits = 5
    let video: CreatorVideo
    @State private var job = ClipJob()
    @State private var product = ""
    @State private var words: Lemon8Copy?
    @State private var made: CreatorVideo?
    @State private var title = ""
    @State private var at = 0.0
    @State private var footage: MediaFile?
    @State private var cover: UIImage?
    @State private var sharing: ShareThing?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ClipSheet(job) {
            Screen("ทำเวอร์ชัน Lemon8", closes: true) {
                if let made, let words, !job.busy { result(made, words) } else { ask }
            } bottom: {
                ClipJobNote(job: job) { dismiss() }
                if !job.busy {
                    if let made { Button("บันทึกคลิป 3:4 ลงเครื่อง") { save(made) }.buttonStyle(.inkLarge) }
                    else if words != nil { Button("ทำคลิปต่อ", action: make).buttonStyle(.inkLarge) }
                    else { Button(action: make) { HStack { Text("ทำเวอร์ชัน Lemon8"); Spacer(minLength: 8); PillNote("ใช้ \(Self.credits) เครดิต") } }.buttonStyle(.inkLarge) }
                }
            }
            .shares($sharing)
        }
        .onAppear { if at == 0 { at = min(1, video.duration / 2) } }
        .onDisappear { if let footage { ClipVersions.forget([footage]) } }
    }

    private var ask: some View {
        Card(spacing: 16) {
            Text("ได้คลิป 3:4 ที่ข้อความไม่หลุดกรอบ รูปปกพร้อมหัวเรื่อง และแคปชันสำหรับ Lemon8 เก็บแยกเป็นคลิปใหม่ ของเดิมไม่เปลี่ยน").font(.app(.body)).foregroundStyle(.ink2)
            TextInput("สินค้าหรือเรื่องในคลิป", text: $product, prompt: "เช่น เซรั่มวิตามินซี", limit: 160).disabled(job.busy)
        }
    }

    @ViewBuilder private func result(_ v: CreatorVideo, _ w: Lemon8Copy) -> some View {
        Card(spacing: 16) {
            Color.n100.aspectRatio(3 / 4, contentMode: .fit).overlay { if let cover { Image(uiImage: cover).resizable().scaledToFill() } else { ProgressView() } }
                .clipShape(.rect(cornerRadius: Metrics.innerRadius, style: .continuous)).frame(maxWidth: 260).frame(maxWidth: .infinity)
                .accessibilityElement().accessibilityLabel("รูปปก \(title)")
            TextInput("ข้อความบนปก", text: $title, limit: 40)
            Field("ภาพปกจากวินาทีที่ \(String(format: "%.1f", at))") { Slider(value: $at, in: 0...max(0.5, video.duration - 0.2), step: 0.1).tint(.ink).frame(minHeight: Metrics.touch).accessibilityLabel("ภาพปกจากวินาทีที่") }
            HStack(spacing: 8) {
                Button("บันทึกรูปปก", systemImage: "square.and.arrow.down") { saveCover() }
                Button("ส่งต่อ", systemImage: "square.and.arrow.up") { if let cover { sharing = ShareThing(cover) } }
            }
            .buttonStyle(.line).disabled(cover == nil)
        }
        // the cover follows the words and the moment, a little after the last change
        .task(id: "\(title)|\(at)") {
            if cover != nil { try? await Task.sleep(for: .milliseconds(350)) }
            guard !Task.isCancelled, let footage, let p = await coverImage(footage) else { return }
            if !Task.isCancelled { cover = p }
        }
        Card(spacing: 12) {
            CardHead("แคปชัน")
            Text(caption(w)).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled)
            Button("คัดลอกแคปชัน", systemImage: "doc.on.doc") { copy(caption(w), "คัดลอกแคปชันแล้ว") }.buttonStyle(.line)
        }
    }

    private func caption(_ w: Lemon8Copy) -> String { w.caption + "\n\n" + w.tags.map { "#" + $0.filter { !$0.isWhitespace } }.joined(separator: " ") }

    private func make() {
        job.run("กำลังเขียนข้อความ") { step in
            if words == nil {
                let script = String(ClipVersions.lines(video).map(\.text).joined(separator: " ").prefix(4000))
                let w: Lemon8Copy = try await API.send("POST", "/v1/ai-tools/lemon8", ["title": video.title, "product": product.trimmingCharacters(in: .whitespaces), "script": script], timeout: 120)
                words = w; title = w.coverTitle
                await Session.shared.refresh()
            }
            step("กำลังจัดคลิปเป็น 3:4", 0.08)
            let f: MediaFile
            if let footage { f = footage } else { f = try await ClipVersions.footage(video); footage = f }
            let name = "\(video.title) Lemon8"
            let p = try await ClipVersions.lemon8(f, editable: ClipVersions.editable(video), name: name)
            let v = try await ClipVersions.keep(p, title: name, label: "Lemon8 3:4", of: video) { part, storing in step(storing ? "กำลังเก็บเข้าคลัง" : "กำลังจัดคลิปเป็น 3:4", 0.08 + part * 0.92) }
            VideoStore.shared.add(v)
            made = v
        }
    }

    /// a still of the clip filling 3:4, with the title in the editor's own look
    private func coverImage(_ f: MediaFile) async -> UIImage? {
        guard let still = await f.frame(at: at, side: 1920), let data = still.jpegData(compressionQuality: 0.95) else { return nil }
        let id = MediaFile.newId("ast"), file = MediaFile.folder.appending(path: "\(id).jpg")
        guard (try? data.write(to: file)) != nil else { return nil }
        defer { try? FileManager.default.removeItem(at: file) }
        let p = ClipVersions.cover(id, width: still.size.width * still.scale, height: still.size.height * still.scale, title: title.trimmingCharacters(in: .whitespacesAndNewlines))
        return await VideoExport.cover(of: p, at: 1, side: 1440).flatMap(UIImage.init(data:))
    }

    private func save(_ v: CreatorVideo) {
        job.run("กำลังโหลดคลิป") { step in
            let f = try await ClipLibrary.file(v) { step("กำลังโหลดคลิป", $0 * 0.95) }
            defer { try? FileManager.default.removeItem(at: f.deletingLastPathComponent()) }
            try await ClipLibrary.toPhotos(f)
            Toast.show("บันทึกลงรูปภาพแล้ว")
        }
    }
    private func saveCover() {
        guard let d = cover?.jpegData(compressionQuality: 0.92) else { return }
        Task {
            let f = URL.temporaryDirectory.appending(path: "cover-\(UUID().uuidString).jpg")
            defer { try? FileManager.default.removeItem(at: f) }
            do { try d.write(to: f); try await ClipLibrary.toPhotos(f); Toast.show("บันทึกรูปปกแล้ว") } catch { Problem.show(error) }
        }
    }
}
