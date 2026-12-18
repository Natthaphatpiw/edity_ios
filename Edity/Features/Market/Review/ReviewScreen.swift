import SwiftUI

/// A draft behind a review link: watch it, pin comments to moments, approve it or ask for changes. The creator sees the same room from the other side.
struct ReviewScreen: View {
    @State private var desk: ReviewDesk
    @State private var session = Session.shared

    init(token: String) { _desk = State(initialValue: ReviewDesk(token)) }

    var body: some View {
        Group {
            if let room = desk.room {
                if room.locked == nil, let review = room.review { ReviewRoomView(desk: desk, room: room, review: review) } else { ReviewGate(desk: desk, room: room) }
            } else {
                Screen("ตรวจคลิป") {
                    if let e = desk.error { Card { EmptyNote(.link, "เปิดลิงก์ตรวจงานไม่ได้", e, button: "ลองใหม่") { Task { await desk.load(first: true) } } } }
                    else { Bone(height: 360, radius: Metrics.cardRadius).accessibilityLabel("กำลังเปิดคลิป"); CardBones(count: 1, height: 140) }
                }
            }
        }
        // what may be seen depends on who is looking
        .task(id: "\(session.ready) \(session.user?.id ?? "")") { guard session.ready else { return }; await desk.load(first: true); await desk.watch() }
        .onDisappear { desk.stop() }
    }
}

/// what stands before the room opens
private struct ReviewGate: View {
    let desk: ReviewDesk
    let room: ReviewRoomData
    @State private var password = ""

    var body: some View {
        Screen("ตรวจคลิป") {
            Card {
                switch room.locked {
                case "expired": EmptyNote(.clock, "ลิงก์นี้หมดอายุแล้ว", "ขอลิงก์ใหม่จาก \(room.ownerName) ได้เลย")
                case "signin": EmptyNote(.user, "\(room.ownerName) ส่งคลิปให้ตรวจ", "ลิงก์นี้เปิดได้เฉพาะอีเมลที่เจ้าของเลือกไว้ เข้าสู่ระบบด้วยอีเมลที่ได้รับเชิญ", button: "เข้าสู่ระบบ") { Router.shared.signIn() }
                case "forbidden": EmptyNote(.user, "บัญชีนี้ยังไม่ได้รับเชิญ", "เข้าสู่ระบบด้วยอีเมลที่ได้รับเชิญ หรือขอให้ \(room.ownerName) เพิ่มอีเมลของคุณ")
                default:
                    IconTile(.shield, 52)
                    CardHead("\(room.ownerName) ส่งคลิปให้ตรวจ")
                    Field("รหัสผ่าน", help: "ขอจากคนที่ส่งลิงก์ให้คุณ") { SecureField("", text: $password).textContentType(.password).submitLabel(.go).fieldBox().accessibilityLabel("รหัสผ่าน") }
                    ActionButton("เปิดดูคลิป", busy: "กำลังเปิด") { try await desk.unlock(password) }.disabled(password.isEmpty)
                }
            }
        }
    }
}

private struct ReviewRoomView: View {
    @Bindable var desk: ReviewDesk
    let room: ReviewRoomData
    let review: ReviewLink
    @State private var asking: Verdict?
    @FocusState private var writing: Bool
    @State private var height: CGFloat = 780
    /// room for the clip to stand beside the words
    @State private var both = false
    enum Verdict: String, Identifiable { case approve, changes; var id: String { rawValue } }

    private var owner: Bool { room.role == "owner" }
    /// the two answers are still open to this person
    private var judges: Bool { !owner && !review.released && review.approvedAt == nil && (room.order.map { room.role == "buyer" && $0.status == .draftSubmitted } ?? true) }

    var body: some View {
        // one arrangement for both widths: a folding phone that closes while a comment is typed keeps the same line, and its keyboard
        HStack(alignment: .top, spacing: -12) {
            if both {
                ReviewPlayer(desk: desk, tall: .infinity).padding(.horizontal, Metrics.gutter).padding(.top, 8).padding(.bottom, 16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            words
                .safeAreaInset(edge: .top, spacing: 0) {
                    if !both { VStack(spacing: 8) { head; ReviewPlayer(desk: desk, tall: writing ? 150 : min(340, max(150, height * 0.34))) }.padding(.bottom, 6).frame(maxWidth: .infinity).background { TopFade(on: true) } }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) { if judges || desk.canWrite { foot } }
                .frame(width: both ? 432 : nil)
        }
        .frame(maxWidth: both ? Metrics.pair : .infinity).frame(maxWidth: .infinity)
        .safeAreaInset(edge: .top, spacing: 0) { if both { head.padding(.bottom, 6).frame(maxWidth: .infinity).background { TopFade(on: true) } } }
        .background { SkyTop() }
        .toolbarVisibility(.hidden, for: .navigationBar).navigationTitle(review.title)
        .sheet(item: $asking) { VerdictSheet(desk: desk, room: room, verdict: $0).inSheet() }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { both = $0.width >= Metrics.twoColumns; if !writing { height = $0.height } }
        .animation(.move, value: writing)
    }

    /// what is asked, and what was said about the clip
    private var words: some View {
        ScrollView {
            VStack(spacing: Metrics.gap) {
                if owner { ReviewOwnerCard(desk: desk, room: room, review: review) } else { ReviewViewerCard(desk: desk, room: room, review: review, judges: judges) }
                ReviewComments(desk: desk, owner: owner)
            }
            .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, both ? 8 : 14).padding(.bottom, 24).frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .refreshable { await desk.load() }
    }

    @Environment(\.dismiss) private var dismiss
    private var head: some View {
        HStack(spacing: 10) {
            RoundButton("chevron.left", "กลับ") { dismiss() }
            VStack(alignment: .leading, spacing: 1) {
                Text(review.title).font(.app(.lead, .semibold)).foregroundStyle(.ink).lineLimit(1).accessibilityAddTraits(.isHeader)
                Text("โดย \(room.ownerName)" + (review.round > 1 ? " รอบที่ \(Int(review.round))" : "")).font(.app(.small)).foregroundStyle(.n700).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if owner {
                Menu {
                    ShareLink(item: review.address) { Label("ส่งลิงก์ให้ลูกค้า", systemImage: "square.and.arrow.up") }
                    Button("คัดลอกลิงก์", systemImage: "doc.on.doc") { copy(review.address.absoluteString) }
                } label: { RoundFace(symbol: "square.and.arrow.up") }.accessibilityLabel("ส่งลิงก์")
            }
        }
        .clearOfWindowButtons()
        .padding(.horizontal, Metrics.gutter).frame(maxWidth: both ? Metrics.pair : Metrics.column + 2 * Metrics.gutter).padding(.top, 6)
    }

    private var foot: some View {
        BottomBar {
            if judges, !writing {
                let pins = desk.current.count { $0.authorRole == "client" }
                Beside(spacing: 8) {
                    Button("ขอแก้" + (pins > 0 ? " \(pins) จุด" : "")) { asking = .changes }.buttonStyle(.lineLarge)
                    Button("อนุมัติ") { asking = .approve }.buttonStyle(.inkLarge)
                }
            }
            if desk.canWrite { CommentBar(desk: desk, owner: owner, writing: $writing) }
        }
    }
}

/// Approving, or sending the pinned comments back, said in full before it happens.
private struct VerdictSheet: View {
    let desk: ReviewDesk
    let room: ReviewRoomData
    let verdict: ReviewRoomView.Verdict
    @State private var name = ReviewDesk.name
    @State private var note = ""
    @State private var session = Session.shared
    @Environment(\.dismiss) private var dismiss

    private var pins: Int { desk.current.count { $0.authorRole == "client" } }
    private var needsName: Bool { verdict == .approve && !session.signedIn }

    var body: some View {
        Panel(verdict == .approve ? "อนุมัติคลิปนี้" : "ส่งให้แก้") {
            Text(text).font(.app(.body)).foregroundStyle(.n700)
            if verdict == .changes { TextInput("สรุปถึงครีเอเตอร์" + (pins > 0 ? " (ไม่บังคับ)" : ""), text: $note, lines: 3...8, limit: 600) }
            if needsName { TextInput("ชื่อของคุณ", text: $name, limit: 60).textContentType(.name) }
            ActionButton(verdict == .approve ? "อนุมัติ" : "ส่งให้แก้", busy: "กำลังส่ง") { try await send() }.disabled(needsName && name.trimmed.isEmpty || verdict == .changes && pins == 0 && note.trimmed.count < 5)
            Button("ยังก่อน") { dismiss() }.buttonStyle(.lineLarge)
        }
    }

    private var text: String {
        if verdict == .approve { return room.order != nil ? "อนุมัติแล้วไฟล์จริงจะเปิดให้ดาวน์โหลดทันที และงานไปขั้นถัดไป อนุมัติแล้วขอแก้เพิ่มในงานนี้ไม่ได้" : "แจ้ง \(room.ownerName) ว่าคลิปนี้ผ่าน ไฟล์จริงจะเปิดเมื่อเจ้าของคลิปได้รับเงินตามที่ตกลงกัน" }
        return (pins > 0 ? "คอมเมนต์ที่ปักไว้ \(pins) จุดจะส่งไปพร้อมกัน" : "ยังไม่ได้ปักคอมเมนต์ในคลิป เขียนสิ่งที่อยากให้แก้ตรงนี้ได้") + (room.order.map { " งานนี้ขอแก้ได้อีก \(Int($0.revisionsLeft)) ครั้ง" } ?? "")
    }

    private func send() async throws {
        if needsName { ReviewDesk.name = name.trimmed }
        let r: ReviewRoomData = try await desk.call("POST", verdict == .approve ? "/approve" : "/changes", verdict == .approve ? ["name": .string(needsName ? name.trimmed : "")] : ["note": .string(note.trimmed)])
        desk.take(r)
        Haptic.done()
        dismiss()
        await Waiting.shared.load(force: true)
    }
}
