import AVKit
import SwiftUI

/// The finished clip: watch it, have it changed with a sentence, take it along.
struct CutResult: View {
    @State private var cut = Cut.shared
    @State private var wish = ""
    @State private var saving: Double?
    @State private var saved: CreatorVideo?
    @State private var sharing: ShareThing?
    @State private var wall: String?
    @State private var resetting = false
    @State private var scrolled = false
    @State private var spot = ScrollPosition(edge: .top)
    @Environment(\.dynamicTypeSize) private var type
    @FocusState private var typing: Bool
    @Environment(\.dismiss) private var dismiss

    private static let fixes = ["ซับใหญ่ขึ้นอีกนิด", "เฮดไลน์เล็กลง ขยับมาตรงกลาง", "เพลงเบาลงหน่อย", "ขอสั้นลงเหลือ 30 วิ"]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let f = cut.file { player(f) }
                VStack(alignment: .leading, spacing: 22) { if cut.preview { whole } else { change; keep; facts } }
                    .frame(maxWidth: Metrics.column, alignment: .leading)
                    .padding(.horizontal, Metrics.gutter).padding(.top, 22).padding(.bottom, 28).frame(maxWidth: .infinity)
                    .environment(\.inCard, true)
                    .background { SheetGround() }
            }
            .padding(.top, 8)
        }
        .scrollPosition($spot)
        // a change is followed on the clip, where its progress and its way out are
        .onChange(of: cut.busy) { if cut.busy { withAnimation(.easeOut(duration: 0.25)) { spot.scrollTo(edge: .top) } } }
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in scrolled = now }
        .safeAreaInset(edge: .top, spacing: 0) { top }
        .safeAreaInset(edge: .bottom, spacing: 0) { if !cut.preview, !typing { foot } }
        .background { SkyTop(tall: true) }
        .shares($sharing)
        .planWall($wall, .hubPlan)
        .confirmationDialog("เริ่มตัดคลิปใหม่ไหม คลิปนี้ยังอยู่ในโปรเจกต์ของคุณ", isPresented: $resetting, titleVisibility: .visible) { Button("ตัดคลิปใหม่") { cut.reset() }; Button("อยู่หน้านี้ต่อ", role: .cancel) {} }
        .onChange(of: cut.file) { saved = nil }
    }

    // MARK: bars

    private var top: some View {
        ZStack {
            Text(cut.preview ? "ตัวอย่าง 15 วินาทีแรก" : "คลิปพร้อมโพสต์แล้ว").font(.app(.lead, .semibold)).foregroundStyle(.ink).multilineTextAlignment(.center).lineLimit(type >= .xxLarge ? 2 : 1).minimumScaleFactor(0.8).padding(.horizontal, 64).accessibilityAddTraits(.isHeader)
            HStack {
                RoundButton("chevron.down", "ย่อ") { dismiss() }
                Spacer()
                if !cut.preview, let f = cut.file { RoundButton("arrow.down.to.line", "บันทึกลงรูปภาพ") { Task { do { try await ClipLibrary.toPhotos(f.url); Toast.show("บันทึกลงรูปภาพแล้ว") } catch { Problem.show(error) } } }.disabled(cut.busy) }
            }
        }
        .clearOfWindowButtons()
        .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.vertical, 6).frame(maxWidth: .infinity)
        .background { TopFade(on: scrolled, tall: true) }
    }

    private var foot: some View {
        Button { if let p = cut.project { Router.shared.cover = .editor(.project(id: p.id)) } } label: { HStack(spacing: 10) { Duo(.pen, 22, onInk: true); Text("แก้ละเอียดใน Editor") } }
            .buttonStyle(.inkLarge).disabled(cut.busy)
            .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 14).padding(.bottom, 8).frame(maxWidth: .infinity)
            .background { LinearGradient(stops: [.init(color: .white.opacity(0), location: 0), .init(color: .white, location: 0.22), .init(color: .white, location: 1)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
    }

    private func player(_ f: MediaFile) -> some View {
        LoopPlayer(url: f.url, shape: f.width > 0 && f.height > 0 ? f.width / f.height : 9 / 16, paused: cut.busy)
            .overlay {
                if cut.busy {
                    // the star is the first to go when the clip is drawn small
                    ViewThatFits(in: .vertical) { changing(star: 92); changing(star: 52); changing(star: nil) }
                    .padding(.horizontal, type >= .xLarge ? 12 : 24).padding(.vertical, 12).frame(maxWidth: .infinity, maxHeight: .infinity).background(.ink.opacity(0.82), in: .rect(cornerRadius: 28, style: .continuous))
                    // the clip's own frame does not grow with the words
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .accessibilityElement(children: .contain)
                }
            }
            .containerRelativeFrame(.vertical) { h, _ in h * 0.56 }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, Metrics.gutter)
    }

    private func changing(star: CGFloat?) -> some View {
        VStack(spacing: star == 92 ? 12 : 8) {
            if let star { Image(.star).resizable().scaledToFit().frame(width: star, height: star).accessibilityHidden(true) }
            Text("กำลังแก้คลิปตามที่ขอ").font(.app(.body, .medium)).foregroundStyle(.white).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            Text("\(Int(cut.shown * 100))%").font(.app(.small)).monospacedDigit().foregroundStyle(.white)
            Capsule().fill(.white.opacity(0.25)).frame(height: 6).overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(.white).frame(width: max(6, g.size.width * cut.shown)) } }
            Button("ยกเลิก") { cut.cancel() }.buttonStyle(QuietButton(colour: .white))
        }
    }

    // MARK: below the clip

    /// the free look: the whole clip is one press away
    private var whole: some View {
        let typical = AI.shared.status?.credits?.typical?.clip.map(Int.init)
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("ชอบแนวนี้ไหม ตัดทั้งคลิปต่อได้เลย").font(.app(.heading, .semibold)).foregroundStyle(.ink)
                Text("คลิปเต็มไม่มีลายน้ำ แก้ต่อได้ทุกชิ้น \(typical.map { "ใช้ราว \($0) เครดิต " } ?? "")คลิปที่เลือกไว้ยังอยู่ครบ").font(.app(.small)).foregroundStyle(.ink2)
            }
            if (Session.shared.user?.credits ?? 0) > 0 || Session.shared.freeAI || AppConfig.shared.digitalSales {
                Button("ตัดทั้งคลิป") { if (Session.shared.user?.credits ?? 0) > 0 || Session.shared.freeAI { full() } else { Router.shared.sheet = .topUp } }.buttonStyle(.inkLarge)
            }
            Button("ตัดคลิปใหม่") { cut.reset() }.buttonStyle(.lineLarge)
        }
        .onPaid(.credits) { await Session.shared.refresh(); full() }
    }
    private func full() { if let o = cut.order { cut.start(o) } }

    private var change: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !said.isEmpty { Text(said).font(.app(.body)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading) }
            Text("อยากแก้ตรงไหน บอก Edity ได้เลย").font(.app(.body, .medium)).foregroundStyle(.ink).padding(.top, said.isEmpty ? 0 : 6)
            ChipRow { ForEach(Self.fixes, id: \.self) { f in Chip(f, on: false) { send(f) } } }
            HStack(alignment: .bottom, spacing: 8) {
                TextField("", text: $wish, prompt: Text("เช่น คำว่า น้ำหอมคุณภาพ ให้เล็กลงแล้วขยับมากลางจอ").foregroundStyle(.muted), axis: .vertical).lineLimit(1...5).focused($typing).fieldBox().accessibilityLabel("อยากแก้ตรงไหน")
                Button("ส่ง") { send(wish) }.buttonStyle(.ink).frame(minHeight: 52).disabled(wish.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .disabled(cut.busy).opacity(cut.busy ? 0.5 : 1)
    }
    private func send(_ t: String) { typing = false; wish = ""; cut.revise(t) }
    private var said: String { withoutPictographs(plainWords(cut.reply ?? cut.made?.summary ?? "")) }

    /// into the library, to another app, or a new clip
    private var keep: some View {
        VStack(spacing: 0) {
            if let v = saved {
                let order = cut.order?.orderId
                Row(.folder, "เก็บแล้ว", sub: order == nil ? "เปิดในคลังวิดีโอ" : "ส่งให้แบรนด์ตรวจ") { dismiss(); Router.shared.go(to: .me, order.map { .videoFor(v.id, order: $0) } ?? .video(v.id)) }
            } else {
                Row(.folder, saving.map { "กำลังเก็บ \(Int($0 * 100))%" } ?? "เก็บเข้าคลังวิดีโอ", chevron: false, action: store) { if saving != nil { ProgressView().tint(.ink) } }
            }
            Hairline()
            Row(.send, "แชร์ไฟล์วิดีโอ", sub: size, chevron: false) { if let f = cut.file { sharing = ShareThing(f.url) } }
            Hairline()
            Row(.scissors, "ตัดคลิปใหม่", chevron: false) { resetting = true }
        }
        .disabled(cut.busy)
    }
    private var size: String { cut.file.map { "\(Fmt.bytes($0.bytes)) \($0.url.pathExtension.uppercased()) \(Int($0.width))×\(Int($0.height))" } ?? "" }

    private func store() {
        guard saving == nil, let f = cut.file else { return }
        Router.shared.needAccount {
            saving = 0
            Task {
                defer { saving = nil }
                do { saved = try await ClipLibrary.save(f, title: cut.project?.name ?? "", project: cut.project) { saving = $0 }; Haptic.done() }
                catch where error.api?.needsPlan == true { wall = error.thai }
                catch { Problem.show(error) }
            }
        }
    }

    @ViewBuilder private var facts: some View {
        if let m = cut.made {
            if !m.fallbacks.isEmpty, !m.plain {
                VStack(alignment: .leading, spacing: 0) {
                    Text(m.reasons.contains { $0.firstMatch(of: /(?i)หนาแน่น|high demand|503|429/) != nil } ? "ตอนนี้คนใช้เยอะ Edity เลยตัดแบบด่วนให้ก่อน" : "บางขั้นตอนไม่สำเร็จ Edity เลยตัดแบบด่วนให้ก่อน").font(.app(.small, .medium)).foregroundStyle(.ink)
                    Button("ตัดใหม่อีกรอบให้ละเอียดขึ้น") { cut.redo() }.buttonStyle(QuietButton(colour: .skyDeep)).disabled(cut.busy)
                }
                .padding(.horizontal, 14).padding(.top, 12).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
            }
            if !m.warnings.isEmpty { Note(m.warnings.prefix(4).joined(separator: "\n"), .warn) }
            CutFacts(stats: m.stats, credits: cut.credits)
        }
        if let s = cut.style { KeepStyle(dna: s, source: cut.order?.reference?.name ?? "คลิปตัวอย่าง", kept: cut.order?.style != nil) }
    }
}

/// A finished file that plays by itself without sound, over and over; a press turns the sound on or stops it.
struct LoopPlayer: View {
    let url: URL
    let shape: CGFloat
    var paused = false
    /// what stands there until the first moving picture
    var poster: String?
    var label = "คลิปที่ตัดแล้ว"
    @State private var player = AVQueuePlayer()
    @State private var loop: AVPlayerLooper?
    /// the clip's own first picture, for a clip without a poster that waits to be played
    @State private var still: UIImage?
    @State private var loud = false
    /// who asked the phone for less movement presses play first
    @State private var stopped = !UIAccessibility.isVideoAutoplayEnabled || UIAccessibility.isReduceMotionEnabled
    @Environment(\.scenePhase) private var phase

    var body: some View {
        PlayerFace(player: player).background { if let poster { Picture(poster).accessibilityHidden(true) } else if let still { Image(uiImage: still).resizable().scaledToFit().accessibilityHidden(true) } else { Color.ink } }.aspectRatio(shape, contentMode: .fit).clipShape(.rect(cornerRadius: 28, style: .continuous))
            .overlay { if stopped, !paused { Image(systemName: "play.fill").font(.system(size: 24)).foregroundStyle(.ink).frame(width: 64, height: 64).background(.white, in: .circle).lift().allowsHitTesting(false) } }
            .contentShape(.rect).onTapGesture { stopped.toggle(); play() }
            .overlay(alignment: .bottomTrailing) {
                if !paused {
                    Button { loud.toggle(); player.isMuted = !loud; if loud { try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback); stopped = false; play() } } label: { Image(systemName: loud ? "speaker.wave.2.fill" : "speaker.slash.fill").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white).frame(width: 44, height: 44).background(.ink.opacity(0.6), in: .circle).padding(10) }
                        .buttonStyle(Press()).accessibilityLabel(loud ? "ปิดเสียง" : "เปิดเสียง")
                }
            }
            .shadow(color: .ink.opacity(0.16), radius: 14, y: 8)
            .accessibilityElement(children: .contain).accessibilityLabel(label).accessibilityAction(named: stopped ? "เล่น" : "หยุด") { stopped.toggle(); play() }
            .task(id: url) {
                loop?.disableLooping()
                player.removeAllItems()
                loop = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
                player.isMuted = !loud
                play()
                still = nil
                guard poster == nil else { return }
                let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
                g.appliesPreferredTrackTransform = true
                g.maximumSize = CGSize(width: 1080, height: 1080)
                still = (try? await g.image(at: .zero).image).map { UIImage(cgImage: $0) }
            }
            .onChange(of: paused) { play() }
            .onChange(of: phase) { play() }
            .onDisappear { player.pause() }
    }
    private func play() { if paused || stopped || phase != .active { player.pause() } else { player.play() } }
}

private struct PlayerFace: UIViewRepresentable {
    let player: AVPlayer
    final class Face: UIView { override static var layerClass: AnyClass { AVPlayerLayer.self }; var video: AVPlayerLayer { layer as! AVPlayerLayer } }
    func makeUIView(context: Context) -> Face { let v = Face(); v.video.player = player; v.video.videoGravity = .resizeAspect; return v }
    func updateUIView(_ v: Face, context: Context) { v.video.player = player }
}
