import SwiftUI

/// Pictures for a clip: drawn, changed or found, kept on this phone.
struct ImagesScreen: View {
    @State private var desk = ImageDesk.shared
    var body: some View {
        ImageStudio(closes: false, room: 6) { files in
            _ = await CutDesk.shared.add(pictures: files)
            Router.shared.go(to: .edity)
        }
        .onChange(of: desk.dry) { if desk.dry { desk.dry = false; Router.shared.sheet = .topUp } }
    }
}

/// the same studio in a sheet, for the clip on the desk
struct ImagePicker: View {
    let room: Int
    let done: ([MediaFile]) -> Void
    @Bindable private var desk = ImageDesk.shared
    init(room: Int, done: @escaping ([MediaFile]) -> Void) { self.room = room; self.done = done }
    var body: some View { NavigationStack { ImageStudio(closes: true, room: room) { done($0) } }.inSheet(topUp: $desk.dry) }
}

private struct ImageStudio: View {
    let closes: Bool
    let room: Int
    let use: ([MediaFile]) async -> Void
    @State private var desk = ImageDesk.shared
    @State private var session = Session.shared

    var body: some View {
        ScrollViewReader { to in
            Screen("สร้างภาพสำหรับคลิป", closes: closes) {
                Text("วาดภาพประกอบ ภาพบรรยากาศ หรือภาพไดคัท แก้ภาพที่ได้ต่อจนถูกใจ หรือเลือกรูปสินค้ามาแต่งให้สะอาด แล้วบันทึกหรือใส่เข้าคลิปได้เลย").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
                ImageForm(desk: desk)
                if let u = session.user { Text(session.freeAI ? "บัญชีทดลองใช้: สร้างภาพได้โดยไม่หักเครดิต" : "คุณมี \(Fmt.number(u.credits)) เครดิต คิดเครดิตเฉพาะภาพที่สร้างสำเร็จ").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4) }
                if !desk.kept { Note("เครื่องนี้เก็บรายการภาพไว้ให้ไม่ได้ บันทึกภาพที่ชอบไว้ก่อนปิดแอป", .warn) }
                ImageShelfPart(desk: desk, room: max(1, room)) { Task { let f = await desk.files(room); if !f.isEmpty { await use(f) } } }.id("shelf")
            } bottom: {
                if let p = desk.problem { Note(p, .bad) }
                if desk.busy { working } else {
                    Button { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil); desk.go() } label: {
                        HStack(spacing: 10) { Text(label); if desk.job != .find, !session.freeAI, let c = desk.cost { Spacer(minLength: 8); PillNote("ราว \(c) เครดิตต่อภาพ") } }
                    }
                    .buttonStyle(.inkLarge).disabled(desk.job != .find && desk.closed || desk.job == .edit && desk.image == nil)
                }
            }
            .onChange(of: desk.arrived) { Task { try? await Task.sleep(for: .milliseconds(150)); withAnimation(.move) { to.scrollTo("shelf", anchor: .top) } } }
        }
        .task(id: session.user?.id) { await desk.open() }
    }

    private var label: String { desk.job == .find ? "หาภาพ" : desk.editing ? "แก้ภาพนี้" : desk.all.isEmpty ? "วาดภาพ" : "วาดภาพใหม่อีกภาพ" }

    private var working: some View {
        HStack(spacing: 12) {
            ProgressView().tint(.ink)
            VStack(alignment: .leading, spacing: 0) {
                Text(desk.working == .edit ? "กำลังแก้ภาพ" : desk.working == .find ? "กำลังหาภาพ" : "กำลังวาดภาพ").font(.app(.body, .medium)).foregroundStyle(.ink)
                TimelineView(.periodic(from: .now, by: 1)) { t in Text("ผ่านไป \(Int(max(0, t.date.timeIntervalSince(desk.started ?? t.date)))) วินาที").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
            }
            Spacer(minLength: 8)
            Button("ยกเลิก") { desk.stop() }.buttonStyle(.lineSmall)
        }
        .padding(.leading, 18).padding(.trailing, 12).frame(minHeight: 60).background(.white, in: .capsule).lift()
    }
}
