import SwiftUI

/// The quickest way in: a line of text becomes an idea. The full forms are one press further.
struct PlannerAddPanel: View {
    /// opens the full form of a kind, with the words typed so far
    let more: (PlannerKind, String) -> Void
    @State private var text = ""
    @FocusState private var typing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Panel("เพิ่มลงแพลนเนอร์", "เก็บเป็นไอเดียไว้ก่อน วันและรายละเอียดใส่ทีหลังได้") {
            TextField("", text: $text, prompt: Text("ไอเดียหรืองาน").foregroundStyle(.muted)).focused($typing).submitLabel(.done).onSubmit(add).fieldBox().accessibilityLabel("ไอเดียหรืองาน")
                .onChange(of: text) { _, t in if t.count > 120 { text = String(t.prefix(120)) } }
            Button("เก็บเป็นไอเดีย", action: add).buttonStyle(.inkLarge).disabled(text.trimmedText.isEmpty)
            VStack(spacing: 0) {
                row(.content, .video, "คลิปพร้อมวันและขั้นตอน", "ใส่วันโพสต์ เช็กลิสต์ และโน้ต")
                Hairline()
                row(.job, .briefcase, "งานจ้าง", "แบรนด์ วันส่ง และค่าจ้าง")
                Hairline()
                row(.income, .coin, "รายรับ", "เงินที่ได้แล้ว หรือที่รอรับ")
            }
        }
        .onAppear { typing = true }
    }

    private func row(_ kind: PlannerKind, _ icon: DuoIcon, _ title: String, _ sub: String) -> some View { Row(icon, title, sub: sub) { more(kind, text.trimmedText) } }

    private func add() {
        let t = text.trimmedText
        guard !t.isEmpty else { return }
        Haptic.tap()
        dismiss()
        Task { await PlannerStore.shared.create(["title": .string(t), "kind": "content", "status": "idea"]) }
    }
}
