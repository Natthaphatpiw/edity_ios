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
    @State private var maker: PictureMaker
    @State private var tips = EditorTips()
    @State private var full = false
    @State private var exporting = false
    @State private var exported = false
    @State private var told = false
    @State private var listing = false
    @State private var typing = false
    /// the box for typing a moment, held here because the keyboard it raises hides the player bar that opens it
    @State private var asking = false
    @State private var typed = ""

    init(model: EditorModel, words: String? = nil) {
        self.model = model
        self.words = words
        _chat = State(initialValue: EditorChat(model))
        _maker = State(initialValue: PictureMaker(model))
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
                        if !tight { PlayerBar(model: model, full: $full, ask: askTime) }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if !full { lower(g.size, wide: wide, tight: tight) }
                }
            }
        }
        .background { if !exporting, !listing { EditorKeys(model: model, stage: stage, timeline: timeline, full: $full, export: export) } }
        .background { if full { Color.ink.ignoresSafeArea() } else { SkyTop() } }
        // a desk of small tools around a picture: past this size the words push the picture out, so names stay readable by the large content viewer
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .statusBarHidden(full)
        .persistentSystemOverlays(full ? .hidden : .automatic)
        .overlay { if exporting { ExportScreen(model: model) { withAnimation(.move) { exporting = false } }.transition(Motion.less ? .opacity : .move(edge: .bottom)) } }
        .sheet(isPresented: $listing) { ProjectList(model: model) }
        .followsKeyboard($typing)
        .alert("ไปที่เวลา", isPresented: $asking) {
            TextField("00:04.25", text: $typed).keyboardType(.numbersAndPunctuation)
            Button("ไป") { if let t = TimeScale.parse(typed) { model.seek(t) } else { model.say("พิมพ์เวลาแบบ 4.25 หรือ 1:02.5", .bad) } }
            Button("ยกเลิก", role: .cancel) {}
        } message: { Text("พิมพ์ได้ละเอียดถึง 0.000001 วินาที เช่น 4.25 หรือ 1:02.5") }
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
        // what น้อง Edity was doing on this project goes on
        .onAppear { maker.goOn(); chat.goOn() }
        .onChange(of: model.project.id) { maker.turn(); chat.turn() }
        .onDisappear {
            maker.tool.leave()
            chat.leave()
            model.leave()
        }
    }

    private func askTime() {
        model.pause()
        typed = TimeScale.clock(model.time, max(2, TimeScale.tick(model.pps).decimals))
        asking = true
    }

    private func lower(_ size: CGSize, wide: Bool, tight: Bool) -> some View {
        let tall = model.panel == .timeline ? (size.height * 0.4).clamped(230...420) : (size.height * (model.panel == .chat ? 0.46 : 0.41)).clamped(256...460)
        return VStack(spacing: 8) {
            if model.panel != .timeline, !tight { ScrubLine(model: model).padding(.horizontal, 18) }
            Group { if model.panel == .timeline { rows } else { EditorTool(model: model, chat: chat, maker: maker) } }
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
    let maker: PictureMaker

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
        case .pictures: PicturePanel(model: model, maker: maker)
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
