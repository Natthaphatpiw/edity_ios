import SwiftUI

/// Sending a draft: the checks that save a round of changes, then a clip from the library into the review room, or a link or a file instead.
struct DraftSheet: View {
    let desk: OrderDesk
    let d: OrderRoom
    @State private var done: Set<String> = []
    @State private var otherWay = false
    @State private var link = ""
    @State private var note = ""
    @State private var picking = false
    @State private var fromFiles = false
    @State private var part: Double?
    @State private var attached: String?
    @State private var limit: Double = 0

    /// every line has to be ticked before a draft can go: each one is a common reason for a redo
    private var checks: [String] {
        let b = d.brief?.structured ?? StructuredBrief()
        return [b.bannedClaims.isEmpty ? "ไม่มีคำอ้างเกินจริง เช่น เห็นผลทันที หายขาด" : "ไม่มีคำที่แบรนด์ห้าม: \(b.bannedClaims.joined(separator: ", "))",
                b.mustShow.isEmpty ? "เห็นสินค้าชัด ไม่หลุดโฟกัส" : "เห็นในคลิปแล้ว: \(b.mustShow)",
                b.lengthSec > 0 ? "ความยาวประมาณ \(b.lengthSec) วินาที" : "ความยาวและจำนวนคลิปตรงกับที่ตกลง"]
            + (d.brief?.threeHooks == true ? ["มีช่วงเปิดคลิปครบ 3 แบบ"] : [])
            + [(d.order.sparkAdsDays ?? 0) > 0 ? "เพลง ภาพ และคลิปที่ใช้ เอาไปยิงแอดได้" : "เพลง ภาพ และคลิปที่ใช้ มีสิทธิ์ใช้จริง"]
    }
    private var ready: Bool { checks.allSatisfy(done.contains) }

    var body: some View {
        Panel(d.order.status == .revisionRequested ? "แก้ร่าง แล้วส่งใหม่" : "ส่งร่างให้แบรนด์ตรวจ", "ส่งให้ตรวจก่อน อย่าเพิ่งลงโพสต์จริง") {
            Button("เปิดตัดคลิปสำหรับงานนี้ใน Edity") { desk.leave { Router.shared.openStudio(StudioStart(order: d.order.id)) } }.buttonStyle(.line)
            VStack(alignment: .leading, spacing: 2) {
                Text("ก่อนส่ง เช็กให้ครบ").font(.app(.body, .semibold)).foregroundStyle(.ink)
                ForEach(checks, id: \.self) { c in TickRow(c, on: Binding { done.contains(c) } set: { if $0 { done.insert(c) } else { done.remove(c) } }) }
            }
            VStack(spacing: 8) {
                Button("เลือกคลิปส่งให้ตรวจ") { desk.leave { Router.shared.go(.videosFor(order: d.order.id)) } }.buttonStyle(.inkLarge).disabled(!ready)
                Text(ready ? "แบรนด์จะปักความเห็นบนคลิปได้เลย" : "ติ๊กให้ครบก่อน ปุ่มส่งจะเปิด").font(.app(.small)).foregroundStyle(.ink2)
            }
            .frame(maxWidth: .infinity)
            Folded("ส่งเป็นลิงก์หรือแนบไฟล์แทน", open: $otherWay) { other }
        }
        .interactiveDismissDisabled(part != nil)
        .mediaPicker($picking, kinds: [.video, .image]) { if let f = $0.first { attach(f) } }
        .mediaPicker($fromFiles, kinds: [.video, .image], fromFiles: true) { if let f = $0.first { attach(f) } }
        .task { if let s: UploadStatus = try? await API.get("/v1/uploads/status"), s.ready { limit = s.maxBytes } }
    }

    private var other: some View {
        VStack(alignment: .leading, spacing: 14) {
            LinkInput(title: "ลิงก์ร่างคลิป", link: $link, help: "เช่น Google Drive ที่เปิดดูได้ทุกคนที่มีลิงก์")
            if let part { ProgressLine("กำลังอัปโหลด", part) }
            else if limit > 0 {
                VStack(alignment: .leading, spacing: 6) {
                    Menu { Button("คลังรูปภาพ", systemImage: "photo.on.rectangle") { picking = true }; Button("ไฟล์ในเครื่อง", systemImage: "folder") { fromFiles = true } } label: { Label("แนบไฟล์คลิป", systemImage: "paperclip") }.buttonStyle(.line)
                    Text(attached.map { "แนบ \($0) แล้ว" } ?? "วิดีโอหรือรูป ไม่เกิน \(Fmt.bytes(limit))").font(.app(.small)).foregroundStyle(.ink2)
                }
            }
            TextInput("ข้อความถึงแบรนด์ (ไม่บังคับ)", text: $note, limit: 300)
            ActionButton(Labels.actionLabel[OrderAction.submitDraft], busy: "กำลังส่ง", style: .lineLarge) {
                try await desk.act(.submitDraft, ["link": .string(link.trimmed)].merging(note.trimmed.isEmpty ? [:] : ["note": .string(note.trimmed)]) { $1 })
            }
            .disabled(!ready || part != nil || !link.isSecureLink)
        }
    }

    private func attach(_ f: MediaFile) {
        guard f.bytes <= limit else { MediaFile.discard(f); return Toast.show("ไฟล์ใหญ่เกิน \(Fmt.bytes(limit)) ส่งเป็นลิงก์แทนได้", .bad) }
        part = 0; attached = nil
        Task {
            defer { part = nil; MediaFile.discard(f) }
            do {
                link = try await Upload.file(f.url, as: .order(d.order.id), name: f.name) { if part != nil { part = $0 } }.url
                attached = f.name
                Haptic.done()
            } catch { if error.thai != nil { Toast.show("อัปโหลดไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่ หรือส่งเป็นลิงก์แทน", .bad) } }
        }
    }
}
