import AVFoundation
import SwiftUI

/// The shelf of sounds: one's own voice and files, the ones in the app, then the ones online. Listen, then put one at the playhead.
struct SoundPanel: View {
    let model: EditorModel
    @State private var voice: VoiceRecorder
    @State private var fromFiles = false
    init(model: EditorModel) {
        self.model = model
        _voice = State(initialValue: VoiceRecorder(model: model))
    }
    @State private var kind = "music"
    @State private var words = ""
    @State private var category = ""
    @State private var shelf = SoundShelf.shared
    @State private var ear = SoundTaste()

    private static let names: [String: [(String, String)]] = [
        "music": [("upbeat", "สดใส"), ("chill", "ชิล"), ("luxury", "หรู นุ่ม"), ("cute", "น่ารัก"), ("hype", "มันส์"), ("acoustic", "อะคูสติก"), ("cinematic", "ซีเนมาติก"), ("funny", "ตลก")],
        "sfx": [("pop", "ป๊อป"), ("whoosh", "วูบ"), ("ding", "ติ๊ง"), ("click", "คลิก"), ("impact", "กระแทก"), ("cash", "เหรียญ"), ("camera", "กล้อง"), ("notify", "แจ้งเตือน"), ("comedy", "ตลก"), ("ambient-hit", "เปิดตัว")],
    ]
    private static let builtIn = ["upbeat-pop": "upbeat", "hype-trap": "hype", "chill-lofi": "chill", "luxury-ambient": "luxury", "text_pop": "pop", "highlight": "ding", "product_reveal": "ambient-hit", "beauty": "ding", "transition": "whoosh", "impact": "impact", "comedy": "comedy", "ui": "click"]

    private struct Line: Identifiable {
        let sound: ShelfSound
        let category: String, note: String, hay: String
        var id: String { sound.id }
    }

    private var lines: [Line] {
        let names = Self.names[kind] ?? [], label = Dictionary(uniqueKeysWithValues: names)
        let own = (kind == "music" ? ShelfSound.music : ShelfSound.effects).map { s in
            Line(sound: s, category: Self.builtIn[s.category] ?? Self.builtIn[s.id] ?? "", note: s.use.replacingOccurrences(of: " · ", with: ", "), hay: "\(s.label) \(s.use) \(s.tags.joined(separator: " "))".lowercased())
        }
        let online = (shelf.sounds[kind] ?? []).map { s in
            let note = [label[s.category], s.author, s.sourceName, s.licence].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
            return Line(sound: ShelfSound(id: s.id, kind: kind, label: s.label, duration: s.duration, use: note, tags: s.tags, category: s.category, url: s.url), category: s.category, note: note, hay: "\(s.label) \(s.title) \(s.tags.joined(separator: " ")) \(label[s.category] ?? "") \(s.author)".lowercased())
        }
        let order = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1.0, $0) })
        return own + online.sorted { (order[$0.category] ?? 99, $0.sound.label) < (order[$1.category] ?? 99, $1.sound.label) }
    }

    var body: some View {
        let all = lines, needle = words.trimmingCharacters(in: .whitespaces).lowercased()
        let used = (Self.names[kind] ?? []).filter { n in all.contains { $0.category == n.0 } }
        let shown = all.filter { (category.isEmpty || $0.category == category) && (needle.isEmpty || $0.hay.contains(needle)) }
        ToolPanel("เสียง", model, scrolls: false) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    own
                    PanelHint("ใช้ในคลิปขายของได้ ไม่ต้องให้เครดิต กดบวกเพื่อวางลงไทม์ไลน์")
                    Segmented([("music", "เพลงประกอบ"), ("sfx", "เสียงเอฟเฟกต์")], value: $kind)
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.fixed(15, .medium)).foregroundStyle(.ink2).accessibilityHidden(true)
                        TextField("", text: $words, prompt: Text(kind == "music" ? "ค้นหาเพลง เช่น ชิล, piano" : "ค้นหาเสียง เช่น ป๊อป, coin").foregroundStyle(.muted)).font(.app(.body)).submitLabel(.search).autocorrectionDisabled().accessibilityLabel(kind == "music" ? "ค้นหาเพลง" : "ค้นหาเสียงเอฟเฟกต์")
                        if !words.isEmpty { Button { words = "" } label: { Image(systemName: "xmark").font(.fixed(13, .semibold)).foregroundStyle(.ink2).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ล้างคำค้น") }
                    }
                    .padding(.leading, 16).frame(minHeight: 48).background(.n100, in: .capsule)
                    if used.count > 1 {
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                Chip("ทั้งหมด", on: category.isEmpty) { category = "" }
                                ForEach(used, id: \.0) { id, name in Chip(name, on: category == id) { category = category == id ? "" : id } }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    ForEach(shown) { row($0) }
                    foot(empty: shown.isEmpty)
                }
                .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onChange(of: kind) {
            category = ""
            ear.stop()
        }
        .task(id: kind) { await shelf.load(kind) }
        .onDisappear {
            ear.stop()
            voice.stop()
        }
        .mediaPicker($fromFiles, kinds: [.audio], limit: 10, fromFiles: true) { files in
            for f in files { model.add(f.asset) }
        }
    }

    /// files of the phone, and the microphone
    @ViewBuilder private var own: some View {
        if voice.recording {
            HStack(spacing: 12) {
                Circle().fill(Color.bad).frame(width: 18, height: 18).scaleEffect(1 + voice.level * 1.2).frame(width: 48, height: 48).accessibilityHidden(true)
                Text("กำลังอัดเสียง \(TimeScale.clock(voice.seconds, 1))").font(.app(.body, .medium)).monospacedDigit().foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                Button("หยุดอัด") { voice.stop() }.buttonStyle(.inkSmall)
            }
            .padding(.trailing, 8).frame(minHeight: 64).background(Color.badTint, in: .rect(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .contain)
            PanelHint("ภาพเล่นไปด้วยโดยปิดเสียงคลิปไว้ เสียงที่อัดจะวางตรงจุดที่เริ่ม")
        } else {
            Beside(spacing: 8) {
                Button {
                    ear.stop()
                    Task { await voice.start() }
                } label: { Label(voice.opening ? "กำลังเปิดไมค์" : voice.keeping ? "กำลังวางเสียง" : "อัดเสียงพากย์", systemImage: "mic").frame(maxWidth: .infinity) }
                .buttonStyle(.line).disabled(voice.keeping || voice.opening)
                Button { ear.stop(); fromFiles = true } label: { Label("ไฟล์ในเครื่อง", systemImage: "folder").frame(maxWidth: .infinity) }.buttonStyle(.line)
            }
        }
        if let t = voice.trouble { Note(t, .bad) }
    }

    private func row(_ l: Line) -> some View {
        let s = l.sound, on = ear.playing == s.id
        return HStack(spacing: 12) {
            Button {
                model.pause()
                ear.toggle(s)
            } label: { Image(systemName: on ? "stop.fill" : "play.fill").font(.fixed(14)).foregroundStyle(on ? .white : .skyInk).frame(width: Metrics.touch, height: Metrics.touch).background(on ? Color.ink : .noteSky, in: .circle) }.buttonStyle(Press()).accessibilityLabel(on ? "หยุด \(s.label)" : "ฟังตัวอย่าง \(s.label)")
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(s.label).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1)
                    Text(s.bpm.map { "\(Int($0)) BPM" } ?? (s.isMusic ? TimeScale.clock(s.duration) : String(format: "%.1f วิ", s.duration))).font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2).fixedSize()
                }
                Text(l.note).font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
            Button {
                Haptic.pick()
                ear.stop()
                model.add(s)
            } label: { Image(systemName: "plus").font(.fixed(17, .semibold)).foregroundStyle(.ink).frame(width: Metrics.touch, height: Metrics.touch).background(.n100, in: .circle) }.buttonStyle(Press()).accessibilityLabel("เพิ่ม \(s.label)")
        }
    }

    @ViewBuilder private func foot(empty: Bool) -> some View {
        let failed = shelf.failed.contains(kind), waits = shelf.sounds[kind] == nil && !failed
        if empty, !waits { PanelHint("ไม่พบเสียงที่ตรงกับที่ค้นหา ลองคำอื่นหรือเลือกหมวดอื่น") }
        if waits {
            HStack(spacing: 8) {
                ProgressView()
                PanelHint("กำลังโหลดคลังเสียงเพิ่มเติม")
            }
        }
        if failed {
            PanelHint("โหลดคลังเสียงเพิ่มเติมไม่ได้ ตอนนี้แสดงเฉพาะเสียงที่มากับแอป")
            TextLink("ลองอีกครั้ง") { Task { await shelf.load(kind) } }
        }
    }
}

/// The online half of the shelf, asked for once while the app is open.
@MainActor @Observable
final class SoundShelf {
    static let shared = SoundShelf()
    private(set) var sounds: [String: [Sound]] = [:]
    private(set) var failed: Set<String> = []
    /// the server answers `{ items, total }`, like every other list
    private struct Answer: Decodable { var items: [Sound] }

    func load(_ kind: String) async {
        guard sounds[kind] == nil else { return }
        failed.remove(kind)
        do { sounds[kind] = (try await API.get("/v1/sounds", ["kind": kind]) as Answer).items } catch { if !(error is CancellationError), !Task.isCancelled { failed.insert(kind) } }
    }
}

/// Plays one sound of the shelf at a time.
@MainActor @Observable
final class SoundTaste {
    private(set) var playing: String?
    @ObservationIgnored private var player: AVPlayer?
    @ObservationIgnored private var end: NSObjectProtocol?

    func toggle(_ s: ShelfSound) {
        if playing == s.id { return stop() }
        stop()
        guard let url = AssetFiles.url(s.asset) ?? AssetFiles.address(s.asset) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        let p = AVPlayer(url: url)
        end = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: p.currentItem, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.stop() } }
        p.play()
        (player, playing) = (p, s.id)
    }

    func stop() {
        end.map(NotificationCenter.default.removeObserver)
        player?.pause()
        (player, end, playing) = (nil, nil, nil)
    }
}
