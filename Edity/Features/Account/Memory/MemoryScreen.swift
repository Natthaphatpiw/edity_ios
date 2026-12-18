import SwiftUI

/// What the AI remembers about this person: the rules they typed, the styles they kept, what it noticed by itself.
struct MemoryScreen: View {
    @State private var memory = Loader<CreatorMemory> { try await API.get("/v1/me/memory") }
    @State private var forgetting = false

    var body: some View {
        Screen("สิ่งที่ AI จำ", refresh: { await Undo.shared.settle(); await memory.load() }) {
            Load(memory) { m in content(m) } skeleton: { CardBones(count: 3, height: 190) }
        }
        .settlesUndo()
        .confirmationDialog("ลบทุกอย่างที่จำไว้?", isPresented: $forgetting, titleVisibility: .visible) {
            Button("ลบทั้งหมด", role: .destructive) { Task { await change("DELETE", "/v1/me/memory", said: "ลืมทั้งหมดแล้ว") } }
            Button("ไม่ลบ", role: .cancel) {}
        }
    }

    @ViewBuilder private func content(_ m: CreatorMemory) -> some View {
        Text("แก้หรือลบข้อไหนก็ได้ ข้อที่คุณพิมพ์บอกใน “กฎของฉัน” สำคัญที่สุด จะปิดความจำไว้ชั่วคราวโดยไม่ลบก็ได้").font(.app(.body)).foregroundStyle(.n700).padding(.horizontal, 2)
        Card {
            SavingSwitch("ให้ AI ใช้ความจำตอนตัดคลิป", sub: m.enabled ? "เปิดอยู่ Edity อ่านโน้ตด้านล่างก่อนตัด และจดสิ่งที่คุณแก้ไว้ใช้ครั้งหน้า" : "ปิดอยู่ Edity จะตัดเหมือนเพิ่งรู้จักคุณ ไม่อ่านและไม่จดอะไรเพิ่ม เหมาะกับตอนอยากลองแนวใหม่ ข้อมูลด้านล่างยังอยู่ เปิดกลับมาใช้ต่อได้", on: m.enabled) { try await turn($0, m) }
        }
        Group {
            RulesCard(notes: m.notes) { memory.set(try await API.send("PUT", "/v1/me/memory/notes", JSONValue.object(["notes": .list($0.map { .string($0) })]))) }
            StylesCard(styles: m.styles) { await change($0, "/v1/me/memory/styles/\($1)", $2, said: nil) }
            HabitsCard(habits: m.habits)
            EventsCard(events: m.events)
        }
        .opacity(m.enabled ? 1 : 0.6)
        if !m.styles.isEmpty || !m.notes.isEmpty || m.habits.edits > 0 { Button("ให้ลืมทั้งหมด") { forgetting = true }.buttonStyle(.danger) }
    }

    private func turn(_ on: Bool, _ m: CreatorMemory) async throws {
        var now = m
        now.enabled = on
        withAnimation(.move) { memory.set(now) }
        do { memory.set(try await API.send("PUT", "/v1/me/memory/enabled", ["enabled": on])) } catch { withAnimation(.move) { memory.set(m) }; throw error }
    }

    /// every change answers with the whole memory
    private func change(_ method: String, _ path: String, _ body: JSONValue? = nil, said: String?) async {
        do {
            let m: CreatorMemory = try await API.send(method, path, body)
            withAnimation(.move) { memory.set(m) }
            if let said { Toast.show(said) }
        } catch { Problem.show(error) }
    }
}

private struct HabitsCard: View {
    let habits: CreatorMemoryHabits
    private func most(_ counts: [String: Double], _ labels: LabelMap) -> String? { counts.max { $0.value < $1.value }.map { labels[$0.key] } }
    private var lines: [String] {
        [habits.edits > 0 ? "ตัดกับ Edity มาแล้ว \(Int(habits.edits)) คลิป" : nil, habits.avgSfxPct.map { "เสียงเอฟเฟกต์เฉลี่ย \(Int($0.rounded()))%" },
         most(habits.captionModes, Labels.captionMode).map { "ซับ: \($0)" }, most(habits.musicModes, Labels.musicMode).map { "เพลง: \($0)" }, most(habits.pacing, Labels.pacing).map { "จังหวะ: \($0)" }].compactMap { $0 }
    }
    var body: some View {
        Card {
            CardHead("สิ่งที่สังเกตได้จากงานของคุณ")
            if lines.isEmpty { Text("ยังไม่มี ตัดครบหนึ่งคลิปแล้ว Edity จะเริ่มจดว่าคุณชอบซับ เพลง และจังหวะแบบไหน").font(.app(.small)).foregroundStyle(.ink2) } else { Points(lines) }
        }
    }
}

private struct EventsCard: View {
    let events: [MemoryEvent]
    private static let words = ["clarify": "ตอบคำถาม", "revise": "ขอแก้", "style": "บันทึกสไตล์", "template": "เทมเพลต"]
    var body: some View {
        Card {
            CardHead("ล่าสุด")
            if events.isEmpty { Text("ยังไม่มีบันทึก").font(.app(.small)).foregroundStyle(.ink2) }
            else {
                Rows(Array(events.prefix(8))) { e in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack { Text(Self.words[e.kind.rawValue] ?? e.kind.rawValue); Spacer(); Text(Fmt.thai(e.at)).monospacedDigit() }.font(.app(.small)).foregroundStyle(.ink2)
                        Text(e.text).font(.app(.body)).foregroundStyle(.ink)
                    }
                    .padding(.vertical, 11)
                }
            }
        }
    }
}
