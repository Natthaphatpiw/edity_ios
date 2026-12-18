import SwiftUI

/// Leaving, undo and redo, the project's name with what can be done to it, and exporting.
struct EditorTopBar: View {
    let model: EditorModel
    let projects: () -> Void
    let export: () -> Void
    let close: () -> Void
    @State private var naming = false
    @State private var name = ""

    var body: some View {
        HStack(spacing: 6) {
            round("chevron.left", "ออกจากห้องตัดต่อ", action: close)
            round("arrow.uturn.backward", "เลิกทำ") { model.undo() }.disabled(!model.canUndo).opacity(model.canUndo ? 1 : 0.4)
            round("arrow.uturn.forward", "ทำซ้ำ") { model.redo() }.disabled(!model.canRedo).opacity(model.canRedo ? 1 : 0.4)
            Menu {
                Button("เปลี่ยนชื่อ", systemImage: "pencil") { name = model.project.name; naming = true }
                Button("รายละเอียดโปรเจกต์", systemImage: "info.circle") {
                    model.select([])
                    model.panel = .project
                }
                Button("โปรเจกต์ของฉัน", systemImage: "square.stack", action: projects)
            } label: {
                VStack(spacing: 0) {
                    Text(model.project.name).font(.app(.label, .semibold)).foregroundStyle(.ink).lineLimit(1)
                    Text(state).font(.fixed(12)).foregroundStyle(.ink2).lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, minHeight: Metrics.touch).contentShape(.rect)
            }
            .accessibilityLabel("โปรเจกต์ \(model.project.name) \(state)")
            Button("ส่งออก", action: export).buttonStyle(.inkSmall).disabled(model.length <= 0)
        }
        .clearOfWindowButtons()
        .padding(.horizontal, 12).padding(.vertical, 4)
        .alert("ชื่อโปรเจกต์", isPresented: $naming) {
            TextField("ชื่อโปรเจกต์", text: $name)
            Button("บันทึก") { model.rename(name) }
            Button("ยกเลิก", role: .cancel) {}
        }
    }

    /// saved here first, and then how it stands with the account
    private var state: String {
        if model.saving { return "กำลังบันทึก…" }
        if !model.kept { return "ใส่คลิปแล้วจะบันทึกให้" }
        let shelf = Projects.shared
        guard shelf.sync.on, let c = shelf.card(model.project.id) else { return "บันทึกในเครื่องแล้ว" }
        return shelf.sync.standing(shelf.sync.line(c)).text
    }

    private func round(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.fixed(16, .semibold)).foregroundStyle(.ink).frame(width: Metrics.touch, height: Metrics.touch).background(.white, in: .circle).lift() }.buttonStyle(Press()).accessibilityLabel(label)
    }
}
