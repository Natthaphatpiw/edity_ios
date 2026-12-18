import SwiftUI

/// Files this project uses that are not on this phone: on their way from the account, or to be picked here by the person who has them.
/// The cut itself is whole either way.
struct GapNote: View {
    let model: EditorModel
    @State private var filling = false

    var body: some View {
        let gaps = model.gaps, own = gaps.filter { $0.source == "upload" }, sync = Projects.shared.sync, id = model.project.id
        Group {
            if !own.isEmpty {
                box {
                    if let m = sync.moving[id], m.to == .device { ProgressLine("กำลังโหลดไฟล์จากบัญชี เหลือ \(own.count) ไฟล์", m.part) } else {
                        line(sync.waiting.contains(id) ? "ไฟล์ของโปรเจกต์นี้อยู่ในบัญชี \(own.count) ไฟล์ รอ Wi-Fi เพื่อโหลด" : "ไฟล์ของโปรเจกต์นี้ไม่อยู่ในเครื่อง \(own.count) ไฟล์ ช่วงที่ใช้จะเห็นเป็นจอว่าง", "ใส่ไฟล์") { model.pause(); filling = true }
                    }
                }
            } else if !gaps.isEmpty {
                // what came from the shelves has an address of its own
                box { line("โหลดไฟล์ประกอบไม่สำเร็จ \(gaps.count) ไฟล์", "ลองอีกครั้ง") { gaps.forEach { model.found($0.id) } } }
            }
        }
        .sheet(isPresented: $filling) { FillSheet(model: model) }
    }

    private func box(@ViewBuilder _ content: () -> some View) -> some View {
        content().padding(.leading, 16).padding(.trailing, 10).padding(.vertical, 8).frame(maxWidth: 420).environment(\.inCard, true).background(.white, in: .rect(cornerRadius: 22, style: .continuous)).lift().padding(8)
    }
    private func line(_ text: String, _ button: String, _ act: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Text(text).font(.app(.small)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
            Button(button, action: act).buttonStyle(.lineSmall)
        }
    }
}

/// Puts missing files back by hand, or asks the account for them.
struct FillSheet: View {
    let model: EditorModel
    /// the ones that were missing when it opened: a filled one stays in the list with a tick
    @State private var asked: [MediaAsset]
    @State private var picking: MediaAsset?
    @State private var wrong: [String: String] = [:]
    @State private var net = Net.shared
    @Environment(\.dismiss) private var dismiss

    init(model: EditorModel) {
        self.model = model
        _asked = State(initialValue: model.gaps.filter { $0.source == "upload" })
    }

    var body: some View {
        let sync = Projects.shared.sync, id = model.project.id, kept = sync.cloud.first { $0.id == id }?.filesKept ?? 0, left = model.missing
        Panel("ใส่ไฟล์ที่ขาด", "เลือกไฟล์เดิมจากเครื่องนี้ จุดตัดและเอฟเฟกต์ยังอยู่ครบ") {
            VStack(spacing: 0) {
                ForEach(asked) { a in
                    row(a, filled: !left.contains(a.id))
                    if a.id != asked.last?.id { Hairline() }
                }
            }
            if let m = sync.moving[id], m.to == .device { ProgressLine("กำลังโหลดไฟล์จากบัญชี", m.part) } else if sync.waiting.contains(id) { SwitchRow("ซิงก์ผ่านเน็ตมือถือด้วย", sub: "ไฟล์รอ Wi-Fi อยู่ เปิดแล้วโหลดได้เลย", on: $net.mobile) }
            VStack(spacing: 10) {
                Button("เสร็จแล้ว") { dismiss() }.buttonStyle(.inkLarge)
                if kept > 0, sync.moving[id] == nil, !sync.waiting.contains(id), asked.contains(where: { left.contains($0.id) }) { Button("โหลดจากบัญชี") { sync.bringFiles(asked: true) }.buttonStyle(.lineLarge) }
            }
        }
        .modifier(FindAgain(asset: $picking) { f, a in await put(f, a) })
    }

    private func row(_ a: MediaAsset, filled: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(a.name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    Text(Self.facts(a)).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if filled { Label("ใส่แล้ว", systemImage: "checkmark").font(.app(.small, .medium)).foregroundStyle(.good) } else { Button("เลือกไฟล์") { wrong[a.id] = nil; picking = a }.buttonStyle(.lineSmall).accessibilityLabel("เลือกไฟล์ \(a.name)") }
            }
            if let w = wrong[a.id] { Text(w).font(.app(.small)).foregroundStyle(.bad) }
        }
        .padding(.vertical, 10)
    }

    static func facts(_ a: MediaAsset) -> String {
        if a.isImage { return (a.width ?? 0) > 0 ? "รูป \(Int(a.width ?? 0)) x \(Int(a.height ?? 0))" : "รูป" }
        return "\(a.isAudio ? "เสียง" : "วิดีโอ") ยาว \(TimeScale.clock(a.duration))"
    }

    private func put(_ f: MediaFile, _ a: MediaAsset) async {
        guard GapMatch.same(a, f) else {
            MediaFile.discard(f)
            wrong[a.id] = GapMatch.refusal(a)
            return
        }
        do {
            _ = try await MediaFile.take(f.url, name: a.name, id: a.id, move: true)
            model.found(a.id)
            Projects.shared.sync.filled(model.project.id)
        } catch { wrong[a.id] = error.thai }
    }
}

/// Whether a picked file is the one the project was made with.
enum GapMatch {
    /// the length or size two copies of one file share; a phone and a browser differ by a few hundredths of a second
    static func same(_ a: MediaAsset, _ f: MediaFile) -> Bool {
        guard a.kind.rawValue == f.kind.rawValue else { return false }
        if a.isImage { return (a.width ?? 0) <= 0 || (a.width == f.width && a.height == f.height) }
        return abs(a.duration - f.duration) < 0.5
    }
    static func refusal(_ a: MediaAsset) -> String { "ไฟล์นี้ไม่ตรงกับที่ใช้ในโปรเจกต์ ของเดิม " + (a.isImage ? "\(Int(a.width ?? 0)) x \(Int(a.height ?? 0)) พิกเซล" : "ยาว \(Int(a.duration.rounded())) วินาที") }
}

/// Picks one file in the place of another, from the photo library or from Files.
private struct FindAgain: ViewModifier {
    @Binding var asset: MediaAsset?
    let found: (MediaFile, MediaAsset) async -> Void
    @State private var wanted: MediaAsset?
    @State private var photos = false
    @State private var files = false

    func body(content: Content) -> some View {
        content
            .confirmationDialog(asset?.name ?? "", isPresented: Binding { asset != nil && asset?.isAudio != true } set: { if !$0 { asset = nil } }, titleVisibility: .visible, presenting: asset) { a in
                Button("เลือกจากคลังรูป") { wanted = a; photos = true }
                Button("เลือกจากไฟล์") { wanted = a; files = true }
                Button("ยกเลิก", role: .cancel) {}
            }
            // sounds are only in Files
            .onChange(of: asset?.id) { if let a = asset, a.isAudio { (wanted, asset) = (a, nil); files = true } }
            .mediaPicker($photos, kinds: kinds) { back($0.first) }
            .mediaPicker($files, kinds: kinds, fromFiles: true) { back($0.first) }
    }

    private var kinds: Set<MediaFile.Kind> { wanted?.isAudio == true ? [.audio] : wanted?.isImage == true ? [.image] : [.video] }

    private func back(_ f: MediaFile?) {
        guard let f, let a = wanted else { return }
        wanted = nil
        Task { await found(f, a) }
    }
}
