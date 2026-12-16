import AVFoundation
import SwiftUI

/// The room itself: the picture, the timeline or a tool, and the tools along the bottom. Wide screens put the picture beside the timeline.
struct EditorRoom: View {
    let model: EditorModel
    /// a request another room hands over, put in the chat's box to be read and sent
    let words: String?
    @State private var stage = StageState()
    @State private var timeline = TimelineState()
    @State private var film = Filmstrips()
    @State private var chat: EditorChat
    @State private var tips = EditorTips()
    @State private var full = false
    @State private var exporting = false
    @State private var exported = false
    @State private var told = false
    @State private var listing = false
    @State private var typing = false

    init(model: EditorModel, words: String? = nil) {
        self.model = model
        self.words = words
        _chat = State(initialValue: EditorChat(model))
    }

    var body: some View {
        GeometryReader { g in
            let wide = g.size.width > g.size.height || g.size.width >= 700
            let layout = wide ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
            // the keyboard leaves little: the picture and the tool keep it
            let tight = typing && !full
            VStack(spacing: 0) {
                if !full, !tight { EditorTopBar(model: model, projects: { listing = true }, export: export, close: close) }
                layout {
                    VStack(spacing: 0) {
                        Stage(model: model, stage: stage, full: full)
                            .overlay(alignment: .bottomTrailing) { if !full, !tight, !exporting, model.panel != .chat { ChatCall(model: model, chat: chat, exported: exported, tips: tips, quiet: !stage.isFit).padding(.bottom, StageHandles.room(model, stage)) } }
                            .overlay(alignment: .top) { if !full { LostFiles(model: model) } }
                            .padding(.horizontal, full ? 0 : 12).padding(.vertical, full ? 0 : 4)
                        if !tight { PlayerBar(model: model, full: $full) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if !full { lower(g.size, wide: wide, tight: tight) }
                }
            }
        }
        .background { if !exporting, !listing { EditorKeys(model: model, stage: stage, timeline: timeline, full: $full, export: export) } }
        .background { if full { Color.ink.ignoresSafeArea() } else { SkyTop() } }
        .statusBarHidden(full)
        .persistentSystemOverlays(full ? .hidden : .automatic)
        .overlay { if exporting { ExportScreen(model: model) { withAnimation(.move) { exporting = false } }.transition(.move(edge: .bottom)) } }
        .sheet(isPresented: $listing) { ProjectList(model: model) }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { n in
            // turning the phone announces a keyboard too: only one that takes room counts
            guard let f = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            let screen = UIScreen.main.bounds, taken = f.width > screen.width * 0.8 && screen.height - f.minY > 120
            if taken != typing { withAnimation(.easeOut(duration: 0.2)) { typing = taken } }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in if typing { withAnimation(.easeOut(duration: 0.2)) { typing = false } } }
        .modifier(SoundBreaks(model: model))
        .onAppear {
            guard !told else { return }
            told = true
            if let words, !words.isEmpty {
                chat.draft = words
                model.panel = .chat
            }
        }
        .task { await AI.shared.load() }
        .onDisappear {
            chat.stop()
            model.leave()
        }
    }

    private func lower(_ size: CGSize, wide: Bool, tight: Bool) -> some View {
        let tall = model.panel == .timeline ? (size.height * 0.4).clamped(230...420) : (size.height * (model.panel == .chat ? 0.46 : 0.41)).clamped(256...460)
        return VStack(spacing: 8) {
            if model.panel != .timeline, !tight { ScrubLine(model: model).padding(.horizontal, 18) }
            Group { if model.panel == .timeline { rows } else { EditorTool(model: model, chat: chat) } }
                .frame(height: wide ? nil : tight ? size.height * 0.62 : tall).frame(maxHeight: wide ? .infinity : nil)
                .frame(maxWidth: .infinity)
                .background(.white, in: .rect(cornerRadius: 28, style: .continuous)).clipShape(.rect(cornerRadius: 28, style: .continuous)).lift()
            if !tight { EditorDock(model: model) }
        }
        .padding(.horizontal, 8).padding(.bottom, 4)
        .frame(width: wide ? (size.width * 0.54).rounded() : nil)
    }

    private var rows: some View {
        VStack(spacing: 8) {
            TimelineBox(model: model, state: timeline, film: film)
            ClipActions(model: model, state: timeline)
        }
        .padding(.top, 6).padding(.bottom, 10)
    }

    private func export() {
        model.pause()
        model.endGesture()
        exported = true
        withAnimation(.move) { exporting = true }
    }

    /// what is open is saved when the room goes away, however it goes
    private func close() { Router.shared.cover = nil }
}

/// The tool in the timeline's place.
private struct EditorTool: View {
    let model: EditorModel
    let chat: EditorChat

    var body: some View {
        switch model.panel {
        case .timeline: EmptyView()
        case .media: MediaPanel(model: model, layer: false)
        case .overlay: MediaPanel(model: model, layer: true)
        case .text: TextPanel(model: model)
        case .captions: CaptionPanel(model: model) { model.panel = .chat }
        case .sound: SoundPanel(model: model)
        case .filter: FilterPanel(model: model)
        case .size: SizePanel(model: model)
        case .stickers: StickerPanel(model: model)
        case .effects: EffectPanel(model: model)
        case .transitions: TransitionPanel(model: model)
        case .backdrop: BackdropPanel(model: model)
        case .pictures: PicturePanel(model: model)
        case .clip: ClipPanel(model: model)
        case .project: ProjectPanel(model: model)
        case .chat: ChatPanel(model: model, chat: chat)
        }
    }
}

/// A call, an alarm or headphones pulled out stop the clip.
private struct SoundBreaks: ViewModifier {
    let model: EditorModel
    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification).receive(on: DispatchQueue.main)) { _ in model.pause() }
            .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.routeChangeNotification).receive(on: DispatchQueue.main)) { n in
                if n.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue { model.pause() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange).receive(on: DispatchQueue.main)) { _ in model.pause() }
    }
}

/// Files of the project that are not on this phone, with the way to bring them back.
private struct LostFiles: View {
    let model: EditorModel
    var body: some View {
        if !model.missing.isEmpty {
            Button {
                let lost = model.project.assets.filter { model.missing.contains($0.id) }
                // what came from the shelves has an address and is fetched again
                lost.filter { $0.source != "upload" }.forEach { model.found($0.id) }
                if lost.contains(where: { $0.source == "upload" }) { model.panel = .media }
            } label: {
                Text("ไม่พบไฟล์ \(model.missing.count) ไฟล์ในเครื่องนี้ แตะเพื่อเลือกใหม่").font(.app(.small, .medium)).foregroundStyle(.warn).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 16).frame(minHeight: Metrics.touch).background(.warnTint, in: .capsule)
            }
            .buttonStyle(Press()).padding(8)
        }
    }
}
