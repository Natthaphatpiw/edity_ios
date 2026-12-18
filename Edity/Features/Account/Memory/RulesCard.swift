import SwiftUI

/// The rules a person typed for the AI, one per line, at most twenty.
struct RulesCard: View {
    let notes: [String]
    let save: ([String]) async throws -> Void
    @State private var text: String
    init(notes: [String], save: @escaping ([String]) async throws -> Void) { self.notes = notes; self.save = save; _text = State(initialValue: notes.joined(separator: "\n")) }

    private var lines: [String] { Array(text.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.prefix(20)) }

    var body: some View {
        Card {
            CardHead("กฎของฉัน")
            TextInput("บรรทัดละข้อ", text: $text, prompt: "ยังไม่มีกฎ พิมพ์ได้เลย", help: "เช่น “ไม่ชอบเพลงดังกลบเสียงพูด” “ปิดท้ายด้วยชวนกดตะกร้าทุกครั้ง”", lines: 5...14)
            ActionButton("บันทึกกฎ", busy: "กำลังบันทึก", style: .ink, ticks: true) { try await save(lines) }.disabled(lines == notes)
        }
        .onChange(of: notes) { _, now in if now != lines { text = now.joined(separator: "\n") } }
    }
}
