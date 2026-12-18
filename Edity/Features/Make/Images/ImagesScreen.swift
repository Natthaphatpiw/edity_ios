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
                if desk.busy {
                    if desk.tool.ask?.job != .find { MayClose("ภาพ") }
                    ToolWorking(title: working, began: desk.tool.began) { desk.tool.giveUp() }
                } else {
                    ToolStopped(tool: desk.tool, asked: \.words) { desk.dry = true }
                    Button { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil); desk.go() } label: {
                        PillWords(label, note: desk.job != .find && !session.freeAI ? desk.cost.map { "ราว \($0) เครดิตต่อภาพ" } : nil)
                    }
                    .buttonStyle(.inkLarge).disabled(desk.job != .find && desk.closed || desk.job == .edit && desk.image == nil)
                }
            }
            .onChange(of: desk.arrived) { Task { try? await Task.sleep(for: .milliseconds(150)); withAnimation(.move) { to.scrollTo("shelf", anchor: .top) } } }
        }
        .task(id: session.user?.id) { await desk.open() }
    }

    private var label: String { desk.job == .find ? "หาภาพ" : desk.editing ? "แก้ภาพนี้" : desk.all.isEmpty ? "วาดภาพ" : "วาดภาพใหม่อีกภาพ" }

    private var working: String {
        let j = desk.tool.ask?.job
        return desk.tool.resumed ? "ทำภาพที่ค้างไว้ต่อ" : j == .edit ? "กำลังแก้ภาพ" : j == .find ? "กำลังหาภาพ" : "กำลังวาดภาพ"
    }
}
