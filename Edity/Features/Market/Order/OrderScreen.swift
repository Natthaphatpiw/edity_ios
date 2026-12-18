import SwiftUI

/// One order, for both sides: the conversation with everything that happened in it, the deal behind it,
/// and the next step always at the foot of the screen.
struct OrderScreen: View {
    /// at the right of the list of chats
    let pane: Bool
    @State private var desk: OrderDesk
    @State private var both = false
    @State private var session = Session.shared
    @Environment(\.scenePhase) private var phase
    @Environment(\.place) private var place

    init(id: String, pane: Bool = false) { self.pane = pane; _desk = State(initialValue: RoomMove.shared.desk(id, pane: pane)) }

    var body: some View {
        Group {
            if let d = desk.d { room(d) }
            else if session.ready, !session.signedIn {
                Screen("ออเดอร์") { Card { EmptyNote(.briefcase, "ออเดอร์", "เข้าสู่ระบบด้วยบัญชีที่เกี่ยวข้องกับออเดอร์นี้", button: "เข้าสู่ระบบ") { Router.shared.signIn() } } }
            } else { Screen("ออเดอร์") { Load(desk.room) { _ in EmptyView() } skeleton: { ChatBones() } } }
        }
        .task(id: session.user?.id) {
            guard session.signedIn else { return }
            await Fees.shared.load()
            if desk.d == nil { await desk.room.load() }
            await desk.lookAtSlip()
            await desk.watch()
        }
        .onAppear { if isFirst { RoomMove.shared.came(desk) } }
        .onDisappear { RoomMove.shared.went(desk, pane: pane) }
        .onChange(of: phase) { _, now in if now == .active, desk.d != nil { Task { await desk.look() } } }
        .onChange(of: desk.d?.order.messages.count, initial: true) { _, _ in if let o = desk.d?.order { ChatReads.shared.read(o) } }
        .onPaid(.order, desk.id) { await desk.look() }
        .sheet(item: $desk.sheet, onDismiss: desk.sheetClosed) { OrderSheetView(desk: desk, sheet: $0).inSheet() }
        .plays($desk.clip)
    }

    /// the room over or beside the list of chats, not the same order opened from somewhere else
    private var isFirst: Bool { pane || place == .chats && Router.shared.paths[.chats] == [.order(desk.id)] }

    private func room(_ d: OrderRoom) -> some View {
        let details = desk.details
        // one arrangement for both widths: a folding phone that closes while a message is typed keeps the same line, and its keyboard
        return HStack(alignment: .top, spacing: -12) {
            Group { if details, !both { OrderDetails(desk: desk, d: d) } else { OrderChat(desk: desk, d: d) } }
                .safeAreaInset(edge: .bottom, spacing: 0) { OrderFoot(desk: desk, d: d, details: details && !both) }
            if both { OrderDetails(desk: desk, d: d, step: false).frame(width: 392) }
        }
        .frame(maxWidth: both ? Metrics.pair : .infinity).frame(maxWidth: .infinity)
        .safeAreaInset(edge: .top, spacing: 0) { OrderHead(desk: desk, d: d, both: both, pane: pane, details: $desk.details) }
        .background { SkyTop() }
        .onGeometryChange(for: Bool.self) { $0.size.width >= Metrics.twoColumns } action: { both = $0 }
        .toolbarVisibility(.hidden, for: .navigationBar).navigationTitle(d.order.title)
    }
}

/// Who it is with, what it is about, how far it is; and the way to the deal behind the conversation.
private struct OrderHead: View {
    let desk: OrderDesk
    let d: OrderRoom
    /// the deal already stands beside the conversation
    let both: Bool
    let pane: Bool
    @Binding var details: Bool
    @State private var router = Router.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        let o = d.order
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                // beside the list there is nothing to go back to
                if !pane || !router.wide { RoundButton("chevron.left", "กลับ") { if pane { router.back() } else { dismiss() } } }
                Button { if d.isBuyer, let c = d.creator { Router.shared.go(.creator(c.handle)) } } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(d.other).font(.app(.lead, .semibold)).foregroundStyle(.ink).lineLimit(1)
                        Text(o.title).font(.app(.small)).foregroundStyle(.n700).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, minHeight: Metrics.touch, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(Press()).accessibilityElement(children: .combine).accessibilityHint(d.isBuyer ? "เปิดโปรไฟล์ครีเอเตอร์" : "")
                // the name of who it is with comes first: in large text this button is a picture
                if both { EmptyView() }
                else if type > .xLarge { RoundButton(details ? "bubble.left" : "list.bullet", details ? "แชท" : "รายละเอียด") { Haptic.pick(); withAnimation(.move) { details.toggle() } } }
                else { Button(details ? "แชท" : "รายละเอียด") { Haptic.pick(); withAnimation(.move) { details.toggle() } }.buttonStyle(.lineSmall).fixedSize() }
                if d.party != nil {
                    SafetyMenu(what: .init(target: .user, id: d.them.id, orderId: o.id, name: d.them.name), label: "รายงาน \(d.them.name)", person: o.blockId == nil ? d.blockable : nil, look: .plain) { await desk.look() }.padding(.horizontal, -8)
                }
            }
            .clearOfWindowButtons()
            Beside(spacing: 10) {
                if let at = o.stage {
                    HStack(spacing: 5) {
                        ForEach(o.path.indices, id: \.self) { i in Capsule().fill(i < at || o.status == .completed ? Color.ink : i == at ? .sky : Color.n300).frame(height: 6) }
                    }
                }
                Text(Labels.orderStatus[o.status]).font(.app(.small, .medium)).foregroundStyle(o.status == .disputed ? .bad : .ink).lineLimit(type.isAccessibilitySize ? 3 : 1).fixedSize(horizontal: !type.isAccessibilitySize, vertical: true)
                if o.stage == nil, !type.isAccessibilitySize { Spacer(minLength: 0) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Labels.orderStatus[o.status] + (o.stage.map { " ขั้นที่ \($0 + 1) จาก \(o.path.count)" } ?? ""))
        }
        .padding(.horizontal, Metrics.gutter).frame(maxWidth: both ? Metrics.pair : Metrics.column + 2 * Metrics.gutter).padding(.top, 6).padding(.bottom, 10).frame(maxWidth: .infinity)
        .background { TopFade(on: true) }
    }
}

/// The buttons of the next step, and under them the line to write in.
private struct OrderFoot: View {
    @Bindable var desk: OrderDesk
    let d: OrderRoom
    let details: Bool
    @FocusState private var writing: Bool

    var body: some View {
        let step = OrderStep.of(d, checking: desk.checking, skipsParcel: desk.skipsParcel, now: .now)
        if step.main != nil || (!details && !d.order.closed) {
            BottomBar {
                // while a message is typed the keyboard needs the room
                if !writing { StepButtons(desk: desk, step: step) }
                if !details, !d.order.closed { composer }
            }
            .animation(.move, value: writing)
            .onChange(of: writing) { desk.writing = writing }
        }
    }

    @ViewBuilder private var composer: some View {
        if writing, !d.order.contactUnlocked { Text("เบอร์และ LINE แลกได้หลังชำระเงิน").font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 6) }
        if d.actingAsDemoCreator, writing { SwitchRow("ตอบในนามครีเอเตอร์ตัวอย่าง", on: $desk.asCreator).padding(.horizontal, 6) }
        HStack(alignment: .bottom, spacing: 8) {
            TextField("", text: $desk.words, prompt: Text(desk.asCreator ? "ตอบแทนครีเอเตอร์" : "พิมพ์ข้อความ").foregroundStyle(.muted), axis: .vertical)
                .lineLimit(1...4).focused($writing).font(.app(.body)).foregroundStyle(.ink).tint(.skyDeep)
                .padding(.horizontal, 18).padding(.vertical, 12).frame(minHeight: 48).background(.white, in: .rect(cornerRadius: 24, style: .continuous)).typedBox(24).lift()
                .accessibilityLabel("ข้อความ")
                .onChange(of: desk.words) { _, t in if t.length > 1000 { desk.words = t.cut(1000) } }
            SendButton(off: desk.words.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                let text = desk.words.trimmingCharacters(in: .whitespacesAndNewlines)
                try await desk.say(text)
                desk.words = ""
                Haptic.tap()
            }
        }
    }
}

private struct SendButton: View {
    let off: Bool
    let send: () async throws -> Void
    @State private var busy = false
    var body: some View {
        Button {
            busy = true
            Task { defer { busy = false }; do { try await send() } catch { Problem.show(error) } }
        } label: {
            ZStack { if busy { ProgressView().tint(.white) } else { Image(systemName: "arrow.up").font(.system(size: 18, weight: .bold)).foregroundStyle(.white) } }
                .frame(width: 48, height: 48).background(off && !busy ? Color.n400 : .ink, in: .circle)
        }
        .buttonStyle(Press()).disabled(off || busy).accessibilityLabel("ส่งข้อความ")
    }
}

private struct StepButtons: View {
    let desk: OrderDesk
    let step: OrderStep
    var body: some View {
        if let m = step.main {
            HStack(spacing: 8) {
                if let b = step.beside { ActionButton(b.title, style: .lineLarge) { try await desk.press(b.act) }.disabled(b.off).frame(maxWidth: 130) }
                ActionButton(m.title, style: PillStyle(kind: step.quiet ? .line : .ink, large: true)) { try await desk.press(m.act) }.disabled(m.off)
            }
            .id(m.title)
        }
    }
}

private struct ChatBones: View {
    var body: some View {
        VStack(spacing: 14) {
            Bone(height: 120, radius: Metrics.cardRadius)
            HStack { Bone(width: 220, height: 48, radius: 20); Spacer() }
            HStack { Spacer(); Bone(width: 180, height: 48, radius: 20) }
            HStack { Bone(width: 250, height: 72, radius: 20); Spacer() }
        }
    }
}
