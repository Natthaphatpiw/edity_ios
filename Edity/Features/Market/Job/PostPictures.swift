import SwiftUI

/// A picture of a post that is being written: seen at once, sent while the person writes on.
@MainActor @Observable
final class PostPicture: Identifiable {
    let id: String
    private(set) var picked: UIImage?
    /// where it is stored; nil while it is on its way
    private(set) var address: String?
    private(set) var problem: String?
    @ObservationIgnored private var name = ""
    var sending: Bool { address == nil && problem == nil }
    var photo: PostPhoto { PostPhoto(id: id, address: address, picked: picked) }

    /// one of an earlier post of the same person
    init(sent address: String) { id = address; self.address = address }
    init(_ file: MediaFile) {
        id = UUID().uuidString
        name = file.name
        Task {
            picked = await file.frame(at: 0, side: 1600)
            MediaFile.discard(file)
            send()
        }
    }

    func send() {
        guard let picked else { problem = Upload.unreadable.message; return }
        problem = nil
        Task { do { address = try await Upload.picture(picked, name: name) } catch { problem = error.thai ?? "อัปโหลดรูปไม่สำเร็จ" } }
    }
}

/// the pictures so far, each with a way to take it out, or to send it again
struct PictureRow: View {
    let d: JobDraft
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        if !d.pictures.isEmpty {
            VStack(alignment: .leading, spacing: 7) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: type.isAccessibilitySize ? 2 : 4), spacing: 8) {
                    ForEach(Array(d.pictures.enumerated()), id: \.element.id) { i, p in tile(p, i + 1) }
                }
                if let e = d.pictures.compactMap(\.problem).first { Text(e).font(.app(.small)).foregroundStyle(.bad) }
            }
        }
    }

    private func tile(_ p: PostPicture, _ n: Int) -> some View {
        PhotoFace(photo: p.photo).opacity(p.address == nil ? 0.5 : 1).background(.n100).aspectRatio(1, contentMode: .fit)
            .clipShape(.rect(cornerRadius: Metrics.tileRadius, style: .continuous))
            .accessibilityElement().accessibilityLabel("รูปที่ \(n)").accessibilityValue(p.sending ? "กำลังอัปโหลด" : p.problem ?? "")
            .overlay {
                if p.sending { ProgressView().tint(.ink).accessibilityHidden(true) }
                else if p.problem != nil { Button { p.send() } label: { Text("ลองใหม่").font(.app(.tiny, .medium)).foregroundStyle(.ink).padding(.horizontal, 10).padding(.vertical, 5).background(.white, in: .capsule).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ส่งรูปที่ \(n) ใหม่") }
            }
            .overlay(alignment: .topTrailing) {
                Button { withAnimation(.move) { d.drop(p) } } label: {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white).frame(width: 26, height: 26).background(.ink.opacity(0.72), in: .circle).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect)
                }
                .buttonStyle(Press()).padding(-4).accessibilityLabel("เอารูปที่ \(n) ออก")
            }
    }
}

/// An old post, from a Facebook group say, read by the AI into the fields of this one.
struct OldPostPanel: View {
    let d: JobDraft
    @State private var text = ""
    @State private var asked = false
    @State private var topUp = false
    /// the same text again, when the answer was lost on the way, is the same work and paid for once
    @State private var run = (text: "", id: "")
    @Environment(\.dismiss) private var dismiss
    private var words: String { d.trimmed(text) }
    private var problem: String? { Check.tooShort(text, 20) }

    var body: some View {
        Panel("วางโพสต์เดิม", "AI จะแยกรายละเอียด งบ จำนวนคน และกำหนดส่งลงช่องให้ แก้ได้ก่อนลงประกาศ") {
            TextInput("ข้อความในโพสต์", text: $text, error: asked ? problem : nil, lines: 8...14, limit: 6000) { problem }
            ActionButton("แยกลงช่องให้", busy: "กำลังอ่านโพสต์") {
                asked = true
                guard problem == nil else { Haptic.failed(); throw Unready() }
                try await withCredits($topUp) { try await read() }
            }
            Text("ใช้เครดิตตามจริง").font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity)
        }
        .inSheet(topUp: $topUp)
    }

    private func read() async throws {
        struct Answer: Decodable { let draft: JobTextDraft }
        if run.text != words { run = (words, AI.newRun()) }
        let a: Answer = try await API.send("POST", "/v1/ai-tools/job-from-text", ["text": words], run: run.id, timeout: 90, headers: ["X-Edity-Step": "job-text"])
        withAnimation(.move) { d.fill(from: a.draft) }
        Haptic.done()
        dismiss()
        await Session.shared.refresh()
    }
}
