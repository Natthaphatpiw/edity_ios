import SwiftUI

/// The finished video: how it should be made, how far it is, and where it goes. Lies over the editor inside its cover, so signing in can still rise above it.
struct ExportScreen: View {
    let model: EditorModel
    let close: () -> Void
    @State private var task = ExportTask()
    @State private var short = 1080.0
    @State private var fps = 30
    @State private var quality = VideoExport.Quality.high
    @State private var look: CGImage?

    private var size: CGSize {
        let f = model.project.aspectRatio.frame, k = short / 1080
        return CGSize(width: (f.width * k / 2).rounded() * 2, height: (f.height * k / 2).rounded() * 2)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("ส่งออกวิดีโอ").font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Spacer()
                if !task.running { Button(action: close) { Image(systemName: "xmark").font(.fixed(15, .semibold)).foregroundStyle(.ink).frame(width: Metrics.touch, height: Metrics.touch).background(.n100, in: .circle) }.buttonStyle(Press()).accessibilityLabel("ปิด") }
            }
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let f = task.file { ExportDone(model: model, file: f) } else { picture }
                    if !task.running { if task.file == nil { choices } } else { working }
                    if let e = task.trouble { Note("ส่งออกไม่สำเร็จ: \(e)", .bad) }
                }
                .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            foot.padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 14)
        }
        .frame(maxWidth: Metrics.column).frame(maxWidth: .infinity)
        .environment(\.inCard, true)
        .background(Color.white.ignoresSafeArea())
        .accessibilityAddTraits(.isModal)
        .task {
            let f = model.project.aspectRatio.frame, k = 640 / max(f.width, f.height)
            look = await VideoExport.still(of: model.project, at: min(model.time, max(0, model.length - 0.05)), size: CGSize(width: (f.width * k).rounded(), height: (f.height * k).rounded()))
        }
        .onDisappear { task.cancel() }
    }

    private var picture: some View {
        let s = model.project.aspectRatio.frame
        return Color.n200.overlay { if let look { Image(decorative: look, scale: 1).resizable().scaledToFill() } }
            .aspectRatio(s.width / s.height, contentMode: .fit).clipShape(.rect(cornerRadius: 20, style: .continuous)).frame(maxHeight: 260).frame(maxWidth: .infinity).accessibilityHidden(true)
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 14) {
            part("ความละเอียด") { ForEach([1080.0, 720], id: \.self) { v in Chip("\(Int(v))p", on: short == v) { short = v } } }
            part("เฟรมเรต") { ForEach([24, 30, 60], id: \.self) { v in Chip("\(v) fps", on: fps == v) { fps = v } } }
            part("คุณภาพ") {
                Chip("สูง (แนะนำสำหรับ TikTok)", on: quality == .high) { quality = .high }
                Chip("ไฟล์เล็ก", on: quality == .small) { quality = .small }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(Int(size.width))×\(Int(size.height)) (\(model.project.aspectRatio.rawValue)) ยาว \(TimeScale.clock(model.length)) ไฟล์ราว \(Fmt.bytes(VideoExport.bytes(model.project, size: size, fps: fps, quality)))").monospacedDigit()
                Text("สร้างไฟล์ในเครื่องของคุณ ไม่อัปโหลดไฟล์")
            }
            .font(.app(.small)).foregroundStyle(.ink2)
            if !model.missing.isEmpty { Note("ไม่พบไฟล์ \(model.missing.count) ไฟล์ในเครื่องนี้ ส่วนที่ใช้ไฟล์นั้นจะว่างในวิดีโอ", .warn) }
        }
    }

    private func part(_ label: String, @ViewBuilder _ chips: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.app(.small)).foregroundStyle(.ink2)
            ChipWrap { chips() }
        }
    }

    private var working: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("กำลังส่งออก").font(.app(.body, .medium))
                Spacer()
                Text("\(Int((task.done * 100).rounded(.down)))%").font(.app(.body, .medium)).monospacedDigit()
            }
            .foregroundStyle(.ink)
            GeometryReader { g in Capsule().fill(.n200).overlay(alignment: .leading) { Capsule().fill(.ink).frame(width: max(8, g.size.width * task.done)) } }.frame(height: 8)
            Text("เปิดแอปค้างไว้จนกว่าจะเสร็จ").font(.app(.small)).foregroundStyle(.ink2)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("กำลังส่งออก").accessibilityValue("\(Int(task.done * 100))%")
    }

    @ViewBuilder private var foot: some View {
        if task.running { Button("ยกเลิก") { task.cancel() }.buttonStyle(.lineLarge) } else if task.file != nil { Button("ส่งออกอีกครั้ง") { task.reset() }.buttonStyle(.lineLarge) } else {
            Button("เริ่มส่งออก") { task.start(model.project, size: size, fps: fps, quality: quality, short: Int(short)) }.buttonStyle(.inkLarge).disabled(model.length <= 0)
        }
    }
}

/// One export at a time, with its progress. The screen stays awake while it runs.
@MainActor @Observable
final class ExportTask {
    private(set) var done = 0.0
    private(set) var running = false
    private(set) var file: MediaFile?
    private(set) var trouble: String?
    @ObservationIgnored private var work: Task<Void, Never>?

    func start(_ p: Project, size: CGSize, fps: Int, quality: VideoExport.Quality, short: Int) {
        guard !running else { return }
        (done, running, file, trouble) = (0, true, nil, nil)
        UIApplication.shared.isIdleTimerDisabled = true
        work = Task {
            defer {
                running = false
                UIApplication.shared.isIdleTimerDisabled = false
            }
            do {
                let made = try await VideoExport.run(project: p, size: size, fps: fps, quality: quality) { [weak self] in self?.done = $0 }
                let name = Self.name(p, short)
                let named = made.deletingLastPathComponent().appending(path: name)
                try? FileManager.default.removeItem(at: named)
                let url = (try? FileManager.default.moveItem(at: made, to: named)) == nil ? made : named
                file = try await MediaFile.measure(url, id: MediaFile.newId("exp"), name: name)
                Haptic.done()
                if let t = p.templateId, Session.shared.signedIn { Task { _ = try? await API.send("POST", "/v1/templates/\(t)/export", JSONValue.object([:])) as JSONValue } }
            } catch is CancellationError {} catch { trouble = error.thai }
        }
    }

    func cancel() { work?.cancel() }
    func reset() { (file, trouble, done) = (nil, nil, 0) }

    private static func name(_ p: Project, _ short: Int) -> String {
        let name = p.name.map { "/\\:?%*|\"<>\n".contains($0) ? "-" : $0 }
        return "\(name.isEmpty ? "edity" : String(String(name).prefix(60)))-\(p.aspectRatio.rawValue.replacingOccurrences(of: ":", with: "x"))-\(short)p.mp4"
    }
}
