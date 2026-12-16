import SwiftUI

struct NameScreen: View {
    @State private var name = Session.shared.user?.name ?? ""
    private var tidy: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        Screen("ชื่อที่แสดง") {
            Card { TextInput("ชื่อที่แสดง", text: $name, limit: 60).textContentType(.name) }
        } bottom: {
            ActionButton("บันทึก", busy: "กำลังบันทึก") {
                try await AuthClient.update(name: tidy)
                await Session.shared.refresh()
                Toast.show("บันทึกโปรไฟล์แล้ว")
                Router.shared.back()
            }
            .disabled(tidy.isEmpty || tidy == Session.shared.user?.name)
        }
    }
}
