import SwiftUI

/// The middle place: น้อง Edity asks what to cut, the answer is a sentence with words to press.
struct ComposerScreen: View { var body: some View { Composer() } }

struct Composer: View {
    /// shown in the studio's cover instead of on the tab: a close button, no tab bar below
    var inCover = false
    @State private var desk = CutDesk.shared
    @State private var cut = Cut.shared
    @State private var session = Session.shared
    /// the clip that waits for another try
    private var held: HeldState? { leaving ? nil : Projects.shared.held.states[HeldCuts.studio] }
    /// it was thrown away and can still be brought back
    @State private var leaving = false
    @State private var scrolled = false
    @State private var replacing = false
    @FocusState private var typing: Bool
    /// the keyboard covers the tab bar. With keys of its own (an iPad's cover, a Mac) the bar stays, and the button above it too
    @State private var keyboard = false
    /// a phone on its side: the star is smaller and the button scrolls with the page, or the two would leave no room for the choices
    @State private var short = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollViewReader { to in
            ScrollView {
                VStack(spacing: 0) {
                    MascotTop(words: greeting, size: short ? 104 : 158)
                    sheet
                }
                .frame(maxWidth: .infinity)
            }
            .onChange(of: desk.asks) { withAnimation(.move) { to.scrollTo(desk.nudge == .reference ? "reference" : "clips", anchor: .center) } }
        }
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in scrolled = now }
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack(spacing: 8) { Spacer(); if inCover { RoundButton("xmark", "ปิด") { dismiss() } } else { AccountPills() } }
                .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.vertical, 6).frame(maxWidth: .infinity)
                .background { TopFade(on: scrolled, tall: true) }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if short { if !inCover, !keyboard { Color.clear.frame(height: Metrics.tabBar) } } else { bar } }
        .onGeometryChange(for: Bool.self) { $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom < 500 } action: { short = $0 }
        .followsKeyboard($keyboard)
        .background { SkyTop(tall: true) }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationTitle("น้อง Edity")
        .settlesUndo()
        .task(id: session.user?.id) { async let a: Void = AI.shared.load(); async let b: Void = desk.loadMemory(); _ = await (a, b) }
        .confirmationDialog(cut.busy ? "มีอีกคลิปกำลังตัดอยู่ หยุดคลิปนั้นแล้วเริ่มคลิปนี้ไหม" : "มีคลิปที่ AI ทำค้างไว้ ลบคลิปนั้นแล้วเริ่มคลิปนี้ไหม", isPresented: $replacing, titleVisibility: .visible) {
            Button(cut.busy ? "หยุดแล้วเริ่มคลิปนี้" : "ลบแล้วเริ่มคลิปนี้", role: .destructive, action: begin)
            Button(cut.busy ? "ไม่หยุด" : "เก็บไว้ก่อน", role: .cancel) {}
        }
    }

    private var greeting: String { desk.nudge == .reference ? "ใส่คลิปต้นแบบก่อน 1 คลิป" : desk.nudge == .clips ? "ใส่คลิปที่ต้องการตัดต่อก่อน" : desk.order.follows ? "อยากให้ตัดตามคลิปไหน ส่งมาได้เลย" : "วันนี้ตัดอะไรดี เติมคำให้หน่อย" }

    private var sheet: some View {
        VStack(alignment: .leading, spacing: 22) {
            if cut.open { if !inCover { CutRow() } } else if let held { HeldRow(state: held, inCover: inCover, drop: dropHeld) }
            if !desk.from.isEmpty { FromNote(from: desk.from) { desk.dropFrom() } }
            Segmented([(StudioStart.Mode.brief, "ให้ Edity คิดให้"), (.reference, "ตัดตามต้นแบบ")], value: $desk.order.mode)
            CutSentence()
            if desk.order.follows { ReferencePart().id("reference") }
            ClipsPart().id("clips")
            NotePart(typing: $typing)
            ExtrasPart()
            MemoryPart()
            VStack(spacing: 10) {
                if short { go }
                Button("ตัดต่อเองใน Editor") { desk.byHand() }.buttonStyle(.lineLarge)
                if let status { Text(status).font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.center).frame(maxWidth: .infinity) }
            }
        }
        .frame(maxWidth: Metrics.column, alignment: .leading)
        .padding(.horizontal, Metrics.gutter).padding(.top, 22).padding(.bottom, 28)
        .frame(maxWidth: .infinity)
        .environment(\.inCard, true)
        .background { SheetGround() }
    }

    private var status: String? {
        let cost = CutCost(order: desk.order)
        guard let u = session.user else { return session.ready ? "ให้ AI ตัดต้องเข้าสู่ระบบก่อน\(AI.shared.bonus.map { " สมัครใหม่ได้ \($0) เครดิตฟรี" } ?? "") กดตัดได้เลย คลิปที่เลือกไว้จะยังอยู่" : nil }
        if session.freeAI { return "บัญชีทดลองใช้: ให้ AI ตัดได้โดยไม่หักเครดิต" }
        return "คุณมี \(Fmt.number(u.credits)) เครดิต ขั้นตอนที่ไม่สำเร็จไม่คิดเครดิต" + (desk.order.tier == .pro && cost.proDiscount > 0 ? " ราคานี้ลดให้สมาชิก Pro \(Int(cost.proDiscount))% แล้ว" : "")
    }

    // MARK: the one button

    private var go: some View {
        Button {
            typing = false
            guard desk.ready() else { return }
            if cut.busy || (held != nil && held != .lost) { replacing = true } else { begin() }
        } label: {
            PillWords(desk.order.missing == .reference ? "เลือกคลิปต้นแบบ" : desk.order.missing == .clips ? "เลือกคลิปของคุณ" : desk.order.follows ? "ตัดตามคลิปต้นแบบ" : "ให้ Edity ตัดให้", note: CutCost(order: desk.order).label)
        }
        .buttonStyle(.inkLarge)
    }

    private var bar: some View {
        VStack(spacing: 0) {
            go
                .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 16).padding(.bottom, 8)
            if !inCover, !keyboard { Color.clear.frame(height: Metrics.tabBar) }
        }
        .frame(maxWidth: .infinity)
        .background { LinearGradient(stops: [.init(color: .white.opacity(0), location: 0), .init(color: .white, location: 0.18), .init(color: .white, location: 1)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
    }

    private func dropHeld() {
        withAnimation(.move) { leaving = true }
        let held = Projects.shared.held, run = held.open(HeldCuts.studio)?.run.id
        Undo.shared.offer("ลบคลิปที่ทำค้างไว้แล้ว") { leaving = false } send: {
            // another clip may have taken its place by now
            if held.open(HeldCuts.studio)?.run.id == run { held.discard(HeldCuts.studio) }
            leaving = false
        }
    }

    private func begin() {
        Haptic.tap()
        // the new clip takes the place of the one that was thrown away: it is too late to bring that back
        if leaving { Undo.shared.now() }
        cut.start(desk.order)
        if !inCover { Router.shared.cover = .studio(StudioStart()) }
    }
}

/// น้อง Edity behind the edge of the sheet, saying one line.
struct MascotTop: View {
    let words: String
    var size: CGFloat = 158
    var body: some View {
        HStack(alignment: .top, spacing: -4) {
            Text(words).font(.app(.lead, .medium)).foregroundStyle(.ink)
                .padding(.horizontal, 18).padding(.vertical, 16).frame(maxWidth: 230, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                .background(.white, in: UnevenRoundedRectangle(topLeadingRadius: 24, bottomLeadingRadius: 24, bottomTrailingRadius: 6, topTrailingRadius: 24, style: .continuous)).lift()
                .padding(.top, 4).padding(.bottom, 22).contentTransition(.opacity).animation(.easeOut(duration: 0.2), value: words)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Image(.star).resizable().scaledToFit().frame(width: size).padding(.bottom, -size * 0.17).accessibilityHidden(true)
        }
        // on a wide screen the two stay together, or the words would hang in the air
        .frame(maxWidth: 440, minHeight: size * 0.86, alignment: .top)
        .padding(.horizontal, Metrics.gutter).padding(.top, 2)
    }
}

/// The clip being made, on the desk: how far it is, one press goes back to it.
struct CutRow: View {
    @State private var cut = Cut.shared
    var body: some View {
        Button { Router.shared.cover = .studio(StudioStart()) } label: {
            HStack(spacing: 12) {
                Image(.starSmall).resizable().scaledToFit().frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.app(.label, .medium)).monospacedDigit().foregroundStyle(.ink)
                    if cut.phase == .working || cut.phase == .rendering { Meter(cut.shown, height: 5) } else { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400)
            }
            .multilineTextAlignment(.leading).padding(14).background(.noteSky, in: .rect(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(Press())
        .accessibilityElement(children: .combine)
    }
    private var title: String {
        switch cut.phase { case .working, .rendering: "กำลังตัดคลิปให้ \(Int(cut.shown * 100))%"; case .asking: "Edity ขอถามก่อนตัด"; case .done: cut.preview ? "ตัวอย่าง 15 วินาทีแรก" : "คลิปพร้อมโพสต์แล้ว"; case .failed: cut.paused ? HeldState.offline.title : "ตัดคลิปไม่สำเร็จ"; case .expired: HeldState.expired.title; case .signIn: "เข้าสู่ระบบก่อนให้ Edity ตัดคลิป"; case .credits: "เครดิตไม่พอสำหรับคลิปนี้"; case .idle: "" }
    }
    private var sub: String { cut.project?.name ?? cut.order?.projectName ?? "" }
}

/// The clip that stopped before it was finished: what happened, and one press goes on with it.
private struct HeldRow: View {
    let state: HeldState
    let inCover: Bool
    let drop: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Button {
                Cut.shared.goOn(asked: true)
                if !inCover, Cut.shared.open { Router.shared.cover = .studio(StudioStart()) }
            } label: {
                HStack(spacing: 12) {
                    Image(.starSmall).resizable().scaledToFit().frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.title).font(.app(.label, .medium)).foregroundStyle(.ink)
                        Text(state.line).font(.app(.small)).foregroundStyle(.ink2)
                        if let a = state.action { Text(a).font(.app(.small, .medium)).foregroundStyle(.skyDeep).padding(.top, 2) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .multilineTextAlignment(.leading).contentShape(.rect)
            }
            .buttonStyle(Press()).disabled(state.action == nil)
            Button(action: drop) { Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(.ink2).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลบคลิปที่ค้างไว้")
        }
        .padding(.leading, 14).padding(.vertical, 14).padding(.trailing, 4).background(.noteSky, in: .rect(cornerRadius: 20, style: .continuous))
    }
}

private struct FromNote: View {
    let from: String
    let drop: () -> Void
    var body: some View {
        HStack(spacing: 4) {
            Text("\(Text(from).fontWeight(.medium)) ใส่ไว้ในช่องคำสั่งแล้ว เลือกคลิปที่ถ่ายได้เลย").font(.app(.small)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
            Button(action: drop) { Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ไม่ใช้")
        }
        .padding(.leading, 14).padding(.vertical, 4).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
    }
}
