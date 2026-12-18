import SwiftUI

extension ReviewLink {
    private var ended: Bool { Fmt.date(expiresAt).map { $0 < .now } ?? false }
    /// what the client did last, in words
    var stateText: String {
        if released { return "ปล่อยไฟล์จริงแล้ว" }
        if approvedAt != nil { return "\((approvedBy ?? "").isEmpty ? "ลูกค้า" : approvedBy!) อนุมัติแล้ว" }
        if ended { return "หมดอายุแล้ว" }
        if changesRequestedAt != nil { return "ลูกค้าขอแก้" }
        return (openCount ?? 0) > 0 ? "เปิดดูแล้ว รอความเห็น" : "ยังไม่มีคนเปิด"
    }
    var stateTone: Tag.Tone { released || approvedAt != nil ? .good : changesRequestedAt != nil && !ended ? .warn : .plain }
    var address: URL { siteLink("/review/\(token)") }
}

/// Every link clients check drafts with.
struct ReviewLinkList: View {
    let store: VideoStore
    var body: some View {
        Load(store.links) { page in
            Card {
                if page.items.isEmpty { EmptyNote(.link, "ยังไม่มีลิงก์ตรวจงาน", "เปิดคลิปในคลังแล้วกด “ส่งลิงก์ให้ลูกค้าตรวจ”") }
                else { Rows(page.items) { ReviewLinkRow(link: $0, store: store) }; MoreRows(store.links) }
            }
        }
    }
}

/// One link: its state, and behind the menu all that can be done with it. A tap opens the review room.
struct ReviewLinkRow: View {
    let link: ReviewLink
    let store: VideoStore
    private enum Asking: Identifiable { case delete, release, edit, version; var id: Self { self } }
    @State private var asking: Asking?

    var body: some View {
        HStack(spacing: 4) {
            Button { Router.shared.go(.review(token: link.token)) } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Text(link.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    Tag(link.stateText, link.stateTone)
                    FactLine("รอบที่ \(Int(link.round))", link.orderId != nil ? "ผูกกับออเดอร์" : LinkGateFields.access.first { $0.0 == link.accessMode }?.1, link.expiresAt.map { "ถึง \(Fmt.thai($0))" }, (link.openCount ?? 0) > 0 ? "เปิดดู \(Int(link.openCount!)) ครั้ง" : nil)
                    if let n = link.commentCount, n > 0 { Text("\(Int(n)) จุดที่ยังไม่แก้").font(.app(.small, .medium)).foregroundStyle(.ink) }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12).contentShape(.rect)
            }
            .buttonStyle(RowPress())
            Button { copy(link.address.absoluteString) } label: { Image(systemName: "doc.on.doc").font(.system(size: 17, weight: .medium)).foregroundStyle(.ink).frame(width: 44, height: 44) }.accessibilityLabel("คัดลอกลิงก์ \(link.title)")
            menu
        }
        .sheet(item: $asking) { what in
            switch what {
            case .delete: AskPanel(title: "ลบลิงก์ตรวจงานนี้", text: "ลูกค้าจะเปิด “\(link.title)” ไม่ได้อีก และคอมเมนต์ในลิงก์นี้หายไปด้วย คลิปในคลังยังอยู่", yes: "ลบลิงก์", no: "ไม่ลบ", deletes: true) { try await store.delete(link) }
            case .release: AskPanel(title: "ปล่อยไฟล์จริงให้ลูกค้า", text: "ทุกคนที่เปิดลิงก์นี้ได้จะดาวน์โหลดคลิปแบบไม่มีลายน้ำได้ทันที ควรทำหลังได้รับเงินครบแล้ว", yes: "ปล่อยไฟล์", no: "ยังก่อน") { try await store.release(link, true) }
            case .edit: ReviewLinkEdit(link: link, store: store)
            case .version: NextRound(link: link)
            }
        }
    }

    private var menu: some View {
        Menu {
            ShareLink(item: link.address) { Label("ส่งต่อลิงก์", systemImage: "square.and.arrow.up") }
            if let order = link.orderId { Button("ดูรายละเอียดงาน", systemImage: "doc.text") { Router.shared.go(.order(order)) } } else {
                if !link.released { Button("ส่งคลิปรอบใหม่", systemImage: "arrow.triangle.2.circlepath") { asking = .version } }
                Button("แก้ชื่อและคนที่เปิดได้", systemImage: "pencil") { asking = .edit }
                if link.released { Button("หยุดปล่อยไฟล์จริง", systemImage: "lock") { Task { do { try await store.release(link, false); Toast.show("หยุดปล่อยไฟล์จริงแล้ว") } catch { Problem.show(error) } } } }
                else { Button("ปล่อยไฟล์จริง", systemImage: "lock.open") { asking = .release } }
            }
            Button("ลบลิงก์", systemImage: "trash", role: .destructive) { asking = .delete }
        } label: { Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(.ink).frame(width: 44, height: 44).contentShape(.rect) }
        .accessibilityLabel("ตัวเลือกของ \(link.title)")
    }
}

/// A question with one clear answer; what the server refuses is said in the sheet itself.
/// `hold`, "กดค้างเพื่อลบคลิป", where a file or work is gone for good: the answer is held down, not pressed.
struct AskPanel: View {
    let title: String, text: String, yes: String, no: String
    var deletes = false
    var hold: String?
    let work: () async throws -> Void
    @State private var bad: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel(title, text) {
            if let bad { Note(bad, .bad) }
            if let hold { HoldButton(title: hold, spoken: yes) { await answer() } } else { ActionButton(yes, style: deletes ? .deleteLarge : .inkLarge) { await answer(); if bad == nil { Haptic.done() } } }
            Button(no) { dismiss() }.buttonStyle(.lineLarge)
        }
    }
    private func answer() async {
        do { bad = nil; try await work(); dismiss() } catch { withAnimation(.move) { bad = error.thai }; Haptic.failed() }
    }
}

/// name, access and end date of a link that is already out
private struct ReviewLinkEdit: View {
    let link: ReviewLink
    let store: VideoStore
    @State private var title: String
    @State private var gate: LinkGate
    @Environment(\.dismiss) private var dismiss

    init(link: ReviewLink, store: VideoStore) {
        self.link = link; self.store = store
        _title = State(initialValue: link.title)
        _gate = State(initialValue: LinkGate(access: link.accessMode, emails: link.allowedEmails.joined(separator: " "), days: nil))
    }

    var body: some View {
        NavigationStack {
            Screen("แก้ลิงก์ตรวจงาน", closes: true) {
                Card(spacing: 18) {
                    TextInput("ชื่อที่ลูกค้าเห็น", text: $title, limit: 120)
                    LinkGateFields(gate: $gate, until: link.expiresAt ?? "", keeps: link.accessMode == .password)
                }
            } bottom: {
                ActionButton("บันทึก", busy: "กำลังบันทึก") {
                    guard gate.check(keeps: link.accessMode == .password) else { return Haptic.failed() }
                    var body = gate.body
                    body["title"] = .string(title.trimmingCharacters(in: .whitespacesAndNewlines))
                    try await API.tell("PATCH", "/v1/reviews/\(link.id)", JSONValue.object(body))
                    await store.loadLinks()
                    dismiss(); Toast.show("บันทึกแล้ว")
                }
            }
        }
        .overlay(alignment: .top) { ToastView() }.presentationDragIndicator(.visible).presentationCornerRadius(32)
    }
}

/// the clip that replaces the one in a link, then the form with that link already chosen
private struct NextRound: View {
    let link: ReviewLink
    @State private var clip: CreatorVideo?
    var body: some View { if let clip { ReviewLinkForm(video: clip, replace: link.id) } else { ClipPicker(title: "เลือกคลิปรอบใหม่") { clip = $0 } } }
}

/// One clip out of the library, in a sheet.
struct ClipPicker: View {
    let title: String
    let pick: (CreatorVideo) -> Void
    @State private var store = VideoStore.shared
    var body: some View {
        NavigationStack {
            Screen(title, closes: true, refresh: { await store.clips.load() }) {
                Load(store.clips) { page in
                    if page.items.isEmpty { Card { EmptyNote(.video, "ยังไม่มีคลิปในคลัง", "อัปโหลดหรือตัดคลิปก่อน แล้วกลับมาเลือกที่นี่") } }
                    else { HowMany(store.clips.total, "คลิป"); TileGrid(gap: 14) { ForEach(page.items) { v in ClipTile(video: v) { pick(v) } } }; MoreRows(store.clips) }
                } skeleton: { TileGrid(gap: 14) { ForEach(0..<4, id: \.self) { _ in Bone(height: 270, radius: 20) } } }
            }
        }
        .presentationDragIndicator(.visible).presentationCornerRadius(32)
    }
}
