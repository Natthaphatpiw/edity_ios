import SwiftUI

/// The client's side: where the draft stands, what to look for, and the real file once it is theirs.
struct ReviewViewerCard: View {
    let desk: ReviewDesk
    let room: ReviewRoomData
    let review: ReviewLink
    let judges: Bool
    @State private var checks = false
    @State private var ticked: Set<Int> = []
    @State private var session = Session.shared
    private static let points = ["เห็นสินค้าชัดและถูกตัว", "ชื่อแบรนด์ ราคา และโปรโมชันถูกต้อง", "ไม่มีคำกล่าวอ้างเกินจริง", "ซับไม่มีคำผิดและไม่บังสินค้า", "ช่วง 3 วินาทีแรกชวนดูต่อ"]

    var body: some View {
        Card {
            if review.released, let file = room.downloadUrl {
                passed("งานผ่านแล้ว ใช้ไฟล์จริงได้เลย")
                SaveClip(title: review.title, address: file)
                if let o = room.order, room.role == "buyer" { Button("ไปขั้นต่อไปของงาน") { Router.shared.go(.order(o.id)) }.buttonStyle(.lineLarge) }
                if room.order == nil { hire }
            } else if review.approvedAt != nil {
                passed("\((review.approvedBy ?? "").isEmpty ? "ลูกค้า" : review.approvedBy!) อนุมัติแล้ว")
                small("รอ \(room.ownerName) ปล่อยไฟล์จริง ลิงก์นี้จะมีปุ่มดาวน์โหลดขึ้นมาเอง")
                hire
            } else if room.order != nil, room.role != "buyer" {
                Text("งานนี้ผู้จ้างเป็นคนอนุมัติ คุณดูคลิปและปักคอมเมนต์ช่วยได้").font(.app(.body)).foregroundStyle(.ink)
                if !session.signedIn { Button("ฉันคือผู้จ้าง เข้าสู่ระบบ") { Router.shared.signIn() }.buttonStyle(.line) }
            } else if let o = room.order, o.status != .draftSubmitted {
                // past this step (paid out, disputed): the order has the rest
                CardHead(o.status == .revisionRequested ? "ส่งให้ครีเอเตอร์แก้แล้ว" : "งานนี้ผ่านขั้นตรวจร่างแล้ว", sub: o.status == .revisionRequested ? "แก้เสร็จแล้วเวอร์ชันใหม่จะมาอยู่ในลิงก์นี้" : "ดูขั้นต่อไปในหน้างาน")
                Button("เปิดหน้างาน") { Router.shared.go(.order(o.id)) }.buttonStyle(.line)
            } else {
                CardHead(review.changesRequestedAt != nil ? "ส่งให้แก้แล้ว รอเวอร์ชันใหม่" : "ดูจบแล้ว เป็นอย่างไรบ้าง")
                Folded("5 ข้อที่ควรเช็กก่อนอนุมัติ", open: $checks) {
                    VStack(spacing: 0) { ForEach(Self.points.indices, id: \.self) { i in TickRow(Self.points[i], on: Binding { ticked.contains(i) } set: { if $0 { ticked.insert(i) } else { ticked.remove(i) } }) } }
                }
            }
        }
    }

    /// the clip passed: said once, in green
    private func passed(_ t: String) -> some View {
        HStack(spacing: 10) { Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundStyle(.good).accessibilityHidden(true); Text(t).font(.app(.heading, .semibold)).foregroundStyle(.ink) }.accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
    }
    private func small(_ t: String) -> some View { Text(t).font(.app(.small)).foregroundStyle(.ink2) }

    /// a draft sent without an order: how to hire this creator through Edity next time
    @ViewBuilder private var hire: some View {
        if let h = room.ownerHandle, !h.isEmpty { Hairline(); Row("อยากจ้าง \(room.ownerName) อีก", sub: "ดูเรตและขอใบเสนอราคา", action: { Router.shared.go(.mediaKit(handle: h)) }) }
    }
}

/// the clean file, into Photos or on to another app
private struct SaveClip: View {
    let title: String
    let address: String
    @State private var part: Double?
    @State private var work: Task<Void, Never>?
    @State private var thing: ShareThing?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let part { ProgressLine("กำลังโหลดไฟล์จริง", part); TextLink("ยกเลิก") { work?.cancel(); self.part = nil } }
            else {
                Button("บันทึกไฟล์จริงลงรูปภาพ") { run { try await ClipLibrary.toPhotos($0); Toast.show("บันทึกลงรูปภาพแล้ว") } }.buttonStyle(.inkLarge)
                Button("แชร์ไฟล์จริง") { run { thing = ShareThing($0) } }.buttonStyle(.lineLarge)
            }
        }
        .shares($thing)
        .onDisappear { work?.cancel() }
    }

    private func run(_ then: @escaping @MainActor (URL) async throws -> Void) {
        part = 0
        work = Task {
            do {
                let f = try await ClipLibrary.file(CreatorVideo(title: title, url: address)) { if part != nil { part = $0 } }
                try await then(f)
            } catch { if !Task.isCancelled { Problem.show(error) } }
            part = nil
        }
    }
}

/// The creator's side: what the client did with the link, and what to do about it.
struct ReviewOwnerCard: View {
    let desk: ReviewDesk
    let room: ReviewRoomData
    let review: ReviewLink
    @State private var asking = false

    private var todo: [ReviewComment] { desk.todo }
    private var state: String {
        if review.released { return "ลูกค้าดาวน์โหลดไฟล์จริงได้แล้ว" }
        if review.approvedAt != nil { return "\((review.approvedBy ?? "").isEmpty ? "ลูกค้า" : review.approvedBy!) อนุมัติแล้ว" }
        if review.changesRequestedAt != nil { return "ลูกค้าขอแก้" + (todo.isEmpty ? "" : " \(todo.count) จุด") }
        return (review.openCount ?? 0) > 0 ? "ลูกค้าเปิดดูแล้ว รอความเห็น" : "ยังไม่มีใครเปิดลิงก์นี้"
    }
    private var help: String {
        if review.released { return "ไฟล์นี้ไม่มีลายน้ำ" }
        if review.approvedAt != nil, room.order == nil { return "ได้รับเงินแล้วกดปล่อยไฟล์จริง ลูกค้าจะดาวน์โหลดจากลิงก์เดิม" }
        return review.watermarked ? "ลูกค้าเห็นคลิปที่มีลายน้ำ คุณเห็นคลิปจริง" : "ลิงก์นี้ไม่มีลายน้ำ ลูกค้าเห็นคลิปจริง"
    }

    var body: some View {
        Card {
            CardHead(state, sub: help)
            Flow(spacing: 8) {
                if !todo.isEmpty, !review.released { ActionButton("ให้ Edity ช่วยแก้ \(todo.count) จุด", busy: "กำลังเปิดใน Editor", style: review.approvedAt == nil ? .ink : .line) { try await fix() } }
                if room.order == nil {
                    if review.released { ActionButton("หยุดปล่อยไฟล์จริง", style: .line) { try await release(false) } }
                    else { Button("ปล่อยไฟล์จริง") { asking = true }.buttonStyle(review.approvedAt != nil ? .ink : .line) }
                }
                if !review.released, let v = review.videoId, !v.isEmpty { Button("ส่งเวอร์ชันใหม่") { Router.shared.go(room.order.map { .videoFor(v, order: $0.id) } ?? .video(v)) }.buttonStyle(.line) }
                if let o = room.order { Button("เปิดหน้างาน") { Router.shared.go(.order(o.id)) }.buttonStyle(.line) }
            }
        }
        .sheet(isPresented: $asking) { AskPanel(title: "ปล่อยไฟล์จริงให้ลูกค้า", text: "ทุกคนที่เปิดลิงก์นี้ได้จะดาวน์โหลดคลิปแบบไม่มีลายน้ำได้ทันที ควรทำหลังได้รับเงินครบแล้ว", yes: "ปล่อยไฟล์", no: "ยังก่อน") { try await release(true) } }
    }

    private func release(_ on: Bool) async throws {
        struct Answer: Decodable { var review: ReviewLink }
        let r: Answer = try await API.send("POST", "/v1/reviews/\(review.id)/release", ["released": JSONValue.bool(on)])
        var x = review
        x.released = r.review.released
        desk.set(x)
        Haptic.done()
    }

    /// opens the clip in the editor with what the client pinned as the first request to Edity
    private func fix() async throws {
        struct Answer: Decodable { var video: CreatorVideo }
        guard let id = review.videoId, !id.isEmpty else { throw APIError(status: 404, message: "ไม่พบคลิปของลิงก์นี้ในคลังวิดีโอ") }
        let v: Answer = try await API.get("/v1/hub/videos/\(id)")
        let lines = todo.map { "- วินาทีที่ \(Fmt.clock($0.timeSec))\(Labels.reviewTags.has($0.tag) ? " (\(Labels.reviewTags[$0.tag]))" : ""): \($0.text)" }
        EditorWords.give("แก้ตามที่ลูกค้าคอมเมนต์ \(todo.count) จุด\n" + lines.joined(separator: "\n") + (ClipVersions.editable(v.video) == nil ? "\n(คลิปนี้เป็นไฟล์ที่เรนเดอร์แล้ว ข้อความเดิมอยู่ในภาพ)" : ""))
        desk.stop()
        Router.shared.cover = .editor(.video(v.video))
    }
}
