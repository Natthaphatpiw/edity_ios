import SwiftUI

/// Picks the project to hand over with the order, sends its footage and attaches it.
struct HandoffSheet: View {
    let desk: OrderDesk
    let id: String
    @State private var clips = Pages<Paged<CreatorVideo>>("/v1/hub/videos", ["project": "1"])
    @State private var projects = Projects.shared
    @State private var pick: Pick?
    @State private var job = ClipJob()

    private enum Pick: Hashable { case here(String), library(String) }
    private struct Choice: Identifiable { let id: Pick; let title, sub: String }
    private var choices: [Choice] {
        projects.cards.sorted { $0.changed > $1.changed }.prefix(8).map { Choice(id: .here($0.id), title: $0.name.isEmpty ? "โปรเจกต์ใน Editor" : $0.name, sub: "อยู่ใน Editor ของเครื่องนี้ แก้ล่าสุด \(Fmt.thai($0.changed))") }
            + clips.items.map { Choice(id: .library($0.id), title: $0.title, sub: "คลังวิดีโอ บันทึกเมื่อ \(Fmt.thai($0.createdAt))") }
    }

    var body: some View {
        Panel("แนบโปรเจกต์ให้แบรนด์", "เลือกโปรเจกต์ที่ใช้ทำคลิปของงานนี้ เฉพาะไฟล์ที่อยู่บนไทม์ไลน์จะถูกส่งไป") {
            if clips.value == nil, choices.isEmpty, case .waiting = clips.phase { RowSkeleton(rows: 2) }
            else if choices.isEmpty, case .failed(let t) = clips.phase { Trouble(text: t) { Task { await clips.load() } } }
            else if choices.isEmpty {
                EmptyNote(.folder, "ยังไม่มีโปรเจกต์ให้แนบ", "โปรเจกต์มาจากคลิปที่ตัดใน Edity แล้วบันทึกเข้าคลังวิดีโอ", button: "ตัดคลิปสำหรับงานนี้") { desk.leave { Router.shared.openStudio(StudioStart(order: id)) } }
            } else {
                VStack(spacing: 8) { ForEach(choices) { c in OptionBox(title: c.title, text: c.sub, on: pick == c.id) { pick = c.id } }; MoreRows(clips, taps: true) }.disabled(job.busy)
                if job.busy || job.error != nil { ClipJobNote(job: job) }
                if !job.busy { Button("แนบโปรเจกต์นี้", action: send).buttonStyle(.inkLarge).disabled(pick == nil) }
            }
        }
        .interactiveDismissDisabled(job.busy)
        .task { await clips.load() }
        .onDisappear { job.cancel() }
    }

    private func send() {
        guard let pick else { return }
        job.run("กำลังส่งฟุตเทจ") { step in
            let p: Project
            switch pick {
            case .here(let id): guard let x = projects.open(id) else { throw APIError(status: 404, message: "ไม่พบโปรเจกต์ที่เลือก ลองเลือกใหม่") }; p = x
            case .library(let id):
                struct One: Decodable { var video: CreatorVideo }
                let v: One = try await API.get("/v1/hub/videos/\(id)")
                guard let x: Project = v.video.projectJson.flatMap({ JSONValue.object($0).decoded() }) else { throw APIError(status: 404, message: "ไม่พบโปรเจกต์ที่เลือก ลองเลือกใหม่") }
                p = x
            }
            let packed = try await ProjectHandoff.pack(p, order: self.id) { step("กำลังส่งฟุตเทจ", $0) }
            try await desk.act(.handoffProject, ["editableProject": packed])
            Toast.show("แนบโปรเจกต์แล้ว")
        }
    }
}
