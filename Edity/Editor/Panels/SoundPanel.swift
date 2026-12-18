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
    @State private var online = Pages<SoundsPage>("/v1/sounds", ["kind": "music"], size: 40)
    @State private var ear = SoundTaste()

    private static let names: [String: [(String, String)]] = [
        "music": [("upbeat", "สดใส"), ("chill", "ชิล"), ("luxury", "หรู นุ่ม"), ("cute", "น่ารัก"), ("hype", "มันส์"), ("acoustic", "อะคูสติก"), ("cinematic", "ซีเนมาติก"), ("funny", "ตลก")],
        "sfx": [("pop", "ป๊อป"), ("whoosh", "วูบ"), ("ding", "ติ๊ง"), ("click", "คลิก"), ("impact", "กระแทก"), ("cash", "เหรียญ"), ("camera", "กล้อง"), ("notify", "แจ้งเตือน"), ("comedy", "ตลก"), ("ambient-hit", "เปิดตัว")],
    ]
    private static let builtIn = ["upbeat-pop": "upbeat", "hype-trap": "hype", "chill-lofi": "chill", "luxury-ambient": "luxury", "text_pop": "pop", "highlight": "ding", "product_reveal": "ambient-hit", "beauty": "ding", "transition": "whoosh", "impact": "impact", "comedy": "comedy", "ui": "click"]

    private struct Line: Identifiable {
        let sound: ShelfSound
        let category: String, note: String
        var id: String { sound.id }
    }

    private var needle: String { words.trimmingCharacters(in: .whitespaces).lowercased() }
    /// the library is searched by the server: a page of it is not all there is
    private var ask: [String: String?] { ["kind": kind, "category": category, "q": needle] }

    /// the sounds that come with the app, searched here
    private var own: [Line] {
        (kind == "music" ? ShelfSound.music : ShelfSound.effects).compactMap { s in
            let cat = Self.builtIn[s.category] ?? Self.builtIn[s.id] ?? ""
            guard category.isEmpty || cat == category, needle.isEmpty || "\(s.label) \(s.use) \(s.tags.joined(separator: " "))".lowercased().contains(needle) else { return nil }
            return Line(sound: s, category: cat, note: s.use.replacingOccurrences(of: " · ", with: ", "))
        }
    }
    private var found: [Line] {
        let label = Dictionary(uniqueKeysWithValues: Self.names[kind] ?? [])
        return online.items.filter { $0.kind.rawValue == kind }.map { s in
            let note = [label[s.category], s.author, s.sourceName, s.licence].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ", ")
            return Line(sound: ShelfSound(id: s.id, kind: kind, label: s.label, duration: s.duration, use: note, tags: s.tags, category: s.category, url: s.url), category: s.category, note: note)
        }
    }
    /// the categories that have something in them
    private var used: [(String, String)] {
        let here = Set((kind == "music" ? ShelfSound.music : ShelfSound.effects).map { Self.builtIn[$0.category] ?? Self.builtIn[$0.id] ?? "" } + (online.value?.categories ?? []))
        return (Self.names[kind] ?? []).filter { here.contains($0.0) }
    }

    var body: some View {
        let own = own, found = found, used = used, stale = online.stale || online.query != ask
        ToolPanel("เสียง", model, scrolls: false) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    ownFiles
                    PanelHint("ใช้ในคลิปขายของได้ ไม่ต้องให้เครดิต กดบวกเพื่อวางลงไทม์ไลน์")
                    Segmented([("music", "เพลงประกอบ"), ("sfx", "เสียงเอฟเฟกต์")], value: $kind)
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").font(.fixed(15, .medium)).foregroundStyle(.ink2).accessibilityHidden(true)
                        TextField("", text: $words, prompt: Text(kind == "music" ? "ค้นหาเพลง เช่น ชิล, piano" : "ค้นหาเสียง เช่น ป๊อป, coin").foregroundStyle(.muted)).font(.app(.body)).submitLabel(.search).autocorrectionDisabled().accessibilityLabel(kind == "music" ? "ค้นหาเพลง" : "ค้นหาเสียงเอฟเฟกต์")
                        if !words.isEmpty { Button { words = "" } label: { Image(systemName: "xmark").font(.fixed(13, .semibold)).foregroundStyle(.ink2).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ล้างคำค้น") }
                    }
                    .padding(.leading, 16).frame(minHeight: 48).background(.n100, in: .rect(cornerRadius: 24, style: .continuous)).typedBox(24)
                    if used.count > 1 {
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                Chip("ทั้งหมด", on: category.isEmpty) { category = "" }
                                ForEach(used, id: \.0) { id, name in Chip(name, on: category == id) { category = category == id ? "" : id } }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    if online.value != nil, !stale { HowMany(own.count + online.total, "เสียง") }
                    ForEach(own) { row($0) }
                    ForEach(found) { row($0).opacity(stale ? 0.6 : 1) }
                    foot(empty: own.isEmpty && found.isEmpty, stale: stale)
                }
                .padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .onChange(of: kind) {
            category = ""
            ear.stop()
        }
        .task(id: ask) {
            if online.query != ask {
                try? await Task.sleep(for: .milliseconds(280))
                guard !Task.isCancelled else { return }
                online.ask(ask)
            }
            await online.load()
        }
        .onDisappear {
            ear.stop()
            voice.stop()
        }
        .mediaPicker($fromFiles, kinds: [.audio], limit: 10, fromFiles: true) { files in
            for f in files { model.add(f.asset) }
        }
    }

    /// files of the phone, and the microphone
    @ViewBuilder private var ownFiles: some View {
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

    @ViewBuilder private func foot(empty: Bool, stale: Bool) -> some View {
        if case .failed(let t) = online.phase {
            PanelHint("โหลดคลังเสียงเพิ่มเติมไม่ได้ ตอนนี้แสดงเฉพาะเสียงที่มากับแอป \(t)")
            TextLink("ลองอีกครั้ง") { Task { await online.load() } }
        } else if online.value == nil || empty && stale {
            HStack(spacing: 8) {
                ProgressView()
                PanelHint("กำลังโหลดคลังเสียงเพิ่มเติม")
            }
        } else if empty { PanelHint("ไม่พบเสียงที่ตรงกับที่ค้นหา ลองคำอื่นหรือเลือกหมวดอื่น") }
        if !stale { MoreRows(online) }
    }
}

/// a page of the online library, with the categories that have sounds
struct SoundsPage: ListPage {
    var items: [Sound] = []
    var nextCursor: String?
    var total: Double = 0
    var categories: [String] = []
    enum CodingKeys: CodingKey { case items, nextCursor, total, categories }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = c.loose(.items) ?? []
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? Double(items.count)
        categories = c.loose(.categories) ?? []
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
