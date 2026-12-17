import SwiftUI

/// What the script should be about.
struct ScriptWish {
    var product = ""
    var points = ""
    var avoid = ""
    var goal = Self.goals[0].0
    var seconds = 45

    static let goals = [
        ("รีวิวสินค้า TikTok Shop ชวนกดตะกร้า", "รีวิวปักตะกร้า"),
        ("คลิป UGC สำหรับยิงแอด เน้นหยุดคนดูใน 3 วินาทีแรก", "คลิปยิงแอด"),
        ("เล่าประสบการณ์ใช้จริง ไม่ขายตรง", "เล่าให้ฟัง"),
        ("คลิปไลฟ์สไตล์สำหรับ Lemon8 อ่านง่าย", "Lemon8"),
    ]
    static let lengths = [(30, "30 วินาที"), (45, "45 วินาที"), (60, "1 นาที"), (90, "1 นาทีครึ่ง")]
}

struct ScriptWishScreen: View {
    @Binding var form: ScriptWish
    /// back to the script that is there already
    let back: (() -> Void)?
    let leave: Leave
    let done: (ScriptData) -> Void
    @State private var work: Task<Void, Never>?
    @State private var failure: APIError?

    private struct Answer: Decodable { let script: ScriptData }

    var body: some View {
        Screen("เขียนสคริปต์", closes: true) {
            Text("ได้ช่วงเปิด 3 แบบ บทพูดทีละช่วง และคำที่ควรเลี่ยง").font(.app(.body)).foregroundStyle(.n700).padding(.horizontal, 6)
            Card(spacing: 18) {
                TextInput("สินค้าหรือเรื่องที่จะพูด", text: $form.product, prompt: "เช่น กันแดดเนื้อเจล SPF50", limit: 160)
                TextInput("จุดเด่นหรือบรีฟจากแบรนด์", text: $form.points, prompt: "ไม่บังคับ", help: "ใส่ราคา โปรโมชัน และสิ่งที่ต้องพูด Edity จะไม่แต่งข้อมูลเพิ่ม", lines: 3...8, limit: 600)
                TextInput("เรื่องที่ห้ามพูด", text: $form.avoid, prompt: "เช่น ชื่อคู่แข่ง คำว่าขาว", limit: 600)
                Field("แนวคลิป") { ChipWrap { ForEach(goals, id: \.0) { g in Chip(g.1, on: form.goal == g.0) { form.goal = g.0 } } } }
                Field("ความยาว") { ChipWrap { ForEach(ScriptWish.lengths, id: \.0) { l in Chip(l.1, on: form.seconds == l.0) { form.seconds = l.0 } } } }
            }
            .disabled(work != nil).opacity(work != nil ? 0.5 : 1)
            if let failure { trouble(failure) }
        } bottom: {
            if work != nil {
                HStack(spacing: 12) {
                    ProgressView()
                    Text("กำลังเขียนบท ใช้เวลาไม่ถึงนาที").font(.app(.label, .medium)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Button("ยกเลิก") { work?.cancel(); work = nil }.buttonStyle(.line)
                }
                .frame(minHeight: 56)
            } else {
                Text(Session.shared.isPro ? "ใช้ราว 1 เครดิต เขียนได้ไม่จำกัดครั้ง" : "ใช้ราว 1 เครดิต แพ็กเกจฟรีเขียนได้เดือนละ 3 ครั้ง").font(.app(.small)).foregroundStyle(.ink2)
                Beside(spacing: 10) {
                    if let back { Button("กลับไปบทเดิม", action: back).buttonStyle(.lineLarge) }
                    Button("เขียนสคริปต์", action: write).buttonStyle(.inkLarge).disabled(form.product.trimmedText.count < 2)
                }
            }
        }
        .onDisappear { work?.cancel() }
    }

    /// a goal kept with an old script that is not in the list stays pickable
    private var goals: [(String, String)] { ScriptWish.goals.contains { $0.0 == form.goal } ? ScriptWish.goals : ScriptWish.goals + [(form.goal, form.goal)] }

    @ViewBuilder private func trouble(_ e: APIError) -> some View {
        Card {
            Note(e.message, .bad)
            if e.needsPlan { Button("ดูแพ็กเกจ Pro") { leave { Router.shared.go(.hubPlan) } }.buttonStyle(.line) }
            else if e.outOfCredits { Button("เติมเครดิต") { leave { Router.shared.sheet = .topUp } }.buttonStyle(.line) }
        }
    }

    private func write() {
        failure = nil
        let f = form
        work = Task {
            do {
                let a: Answer = try await API.send("POST", "/v1/ai-tools/script", JSONValue.object(["product": .string(f.product.trimmedText), "sellingPoints": .string(f.points.trimmedText), "avoid": .string(f.avoid.trimmedText), "goal": .string(f.goal), "durationSec": .number(Double(f.seconds))]), timeout: 90)
                try Task.checkCancellation()
                work = nil
                Haptic.done()
                done(a.script)
                await Session.shared.refresh()
            } catch {
                guard !Task.isCancelled else { return }
                work = nil
                Haptic.failed()
                withAnimation(.move) { failure = error.api ?? APIError(status: 0, message: error.thai ?? "ทำไม่สำเร็จ ลองอีกครั้ง") }
            }
        }
    }
}
