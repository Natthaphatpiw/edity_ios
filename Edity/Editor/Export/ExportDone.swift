import SwiftUI

/// The finished file: watch it, save it to Photos, share it, keep it in the video library.
struct ExportDone: View {
    let model: EditorModel
    let file: MediaFile
    @State private var keeping: Double?
    @State private var kept: CreatorVideo?
    @State private var wall: String?
    @State private var sharing: ShareThing?

    var body: some View {
        VStack(spacing: 16) {
            LoopPlayer(url: file.url, shape: file.width / max(1, file.height)).frame(maxHeight: 380)
            Text(verbatim: "\(Fmt.bytes(file.bytes)) MP4 \(Int(file.width))×\(Int(file.height))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
            ActionButton("บันทึกลงรูปภาพ", busy: "กำลังบันทึก") {
                try await ClipLibrary.toPhotos(file.url)
                Toast.show("บันทึกลงรูปภาพแล้ว")
            }
            VStack(spacing: 0) {
                if let v = kept {
                    Row(.folder, "เก็บแล้ว", sub: "เปิดในคลังวิดีโอ") {
                        Router.shared.cover = nil
                        Router.shared.go(to: .me, .video(v.id))
                    }
                } else { Row(.folder, keeping.map { "กำลังเก็บ \(Int($0 * 100))%" } ?? "เก็บเข้าคลังวิดีโอ", chevron: false, action: keep) { if keeping != nil { ProgressView().tint(.ink) } } }
                Hairline()
                Row(.send, "แชร์ไฟล์วิดีโอ", chevron: false) { sharing = ShareThing(file.url) }
            }
            if let wall {
                VStack(alignment: .leading, spacing: 4) {
                    Text(wall).font(.app(.small)).foregroundStyle(.bad)
                    if Session.shared.user?.plan != .pro {
                        TextLink("ดูแพ็กเกจ Pro") {
                            Router.shared.cover = nil
                            Router.shared.go(.hubPlan)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .shares($sharing)
    }

    private func keep() {
        guard keeping == nil else { return }
        Router.shared.needAccount {
            keeping = 0
            wall = nil
            Task {
                defer { keeping = nil }
                do {
                    kept = try await ClipLibrary.save(file, title: model.project.name, project: model.project) { keeping = $0 }
                    Haptic.done()
                } catch where error.api?.needsPlan == true { wall = error.thai } catch { Problem.show(error) }
            }
        }
    }
}
