import SwiftUI

/// What the AI is told about the product. Lives in the form, so closing the sheet to top up keeps it.
struct SmartAsk: Equatable {
    var product = "", points = "", audience = ""
    mutating func take(_ d: CampaignDraft) {
        if !d.product.isEmpty || product.isEmpty { product = d.product }
        if !d.points.isEmpty || points.isEmpty { points = String(d.points.prefix(600)) }
    }
}

/// The AI writes a first version of the brief; nothing in the form changes until the employer takes it.
struct SmartBriefSheet: View {
    @Binding var ask: SmartAsk
    let draft: CampaignDraft
    let fixedPrice: Bool
    let use: (CampaignDraft, [String]) -> Void
    @State private var out: SmartBriefDraft?
    @State private var trouble: String?
    @State private var broke = false
    @State private var busy = false
    @Environment(\.dismiss) private var dismiss
    private struct Answer: Decodable { let draft: SmartBriefDraft }

    var body: some View {
        Panel("ให้ AI ร่างบรีฟ", out == nil ? "ใช้เฉพาะข้อมูลที่คุณใส่ ยิ่งบอกละเอียดยิ่งตรง ใช้เครดิตเมื่อเขียนสำเร็จเท่านั้น" : "อ่านก่อนใช้ แก้ทุกอย่างได้ในแบบฟอร์ม") {
            if let out { written(out) } else { questions }
        }
        .interactiveDismissDisabled(busy)
    }

    @ViewBuilder private var questions: some View {
        Group {
            TextInput("สินค้า", text: $ask.product, prompt: "เช่น สบู่สมุนไพรทำมือ ก้อนละ 89 บาท", limit: 120)
            TextInput("จุดขาย", text: $ask.points, prompt: "ไม่มีน้ำหอม\nกลิ่นใบเตยจากใบจริง", help: "ไม่บังคับ บรรทัดละข้อ", lines: 3...7, limit: 600)
            TextInput("ลูกค้าเป็นใคร", text: $ask.audience, prompt: "เช่น คนผิวแพ้ง่าย อายุ 25 ถึง 40", help: "ไม่บังคับ", limit: 200)
        }
        .disabled(busy)
        if let trouble {
            Note(trouble, .bad)
            if broke, AppConfig.shared.digitalSales { Button("เติมเครดิต") { afterClosing({ dismiss() }) { Router.shared.sheet = .topUp } }.buttonStyle(.lineSmall) }
        }
        ActionButton("เขียนบรีฟ", busy: "กำลังเขียน") { await write() }
    }

    private func write() async {
        let name = ask.product.trimmingCharacters(in: .whitespacesAndNewlines)
        guard name.count >= 2 else { trouble = "ใส่ชื่อสินค้าก่อน AI จะได้รู้ว่าเขียนถึงอะไร"; return }
        busy = true; trouble = nil; broke = false
        defer { busy = false }
        let body: JSONValue = [
            "productName": .string(name), "goal": .string(draft.goal.rawValue), "category": .string(draft.category.rawValue),
            "targetAudience": .string(ask.audience.trimmingCharacters(in: .whitespacesAndNewlines)), "keyPoints": .string(CampaignDraft.lines(ask.points).joined(separator: ", ")),
            "evergreen": .bool(draft.evergreen), "threeHooks": .bool(draft.threeHooks), "sparkAdsDays": .number(draft.sparkAdsDays), "editableHandoff": .bool(draft.editableHandoff),
        ]
        do {
            let r: Answer = try await API.send("POST", "/v1/ai-tools/smart-brief", body, timeout: 90)
            withAnimation(.move) { out = r.draft }
            Haptic.done()
            await Session.shared.refresh()
        } catch { broke = error.api?.outOfCredits == true; trouble = error.thai }
    }

    @ViewBuilder private func written(_ o: SmartBriefDraft) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(o.title).font(.app(.lead, .semibold))
            Text(o.body).font(.app(.body)).textSelection(.enabled)
        }
        .foregroundStyle(.ink)
        part("แนวเปิดคลิป", o.hookSuggestions)
        part("ข้อควรระวังของสินค้าหมวดนี้", o.complianceWarnings)
        if !fixedPrice, o.recommendedBudgetMin > 0 {
            VStack(alignment: .leading, spacing: 2) {
                Text("งบตั้งต้นที่ AI เสนอ \(Fmt.baht(o.recommendedBudgetMin)) ถึง \(Fmt.baht(o.recommendedBudgetMax)) ต่อคน").font(.app(.body, .medium)).foregroundStyle(.ink).monospacedDigit()
                Text("เป็นตัวเลขไว้เริ่มคุย ไม่ใช่ราคากลางของตลาด").font(.app(.small)).foregroundStyle(.ink2)
            }
            .plate()
        }
        Button("ใช้ร่างนี้") { take(o) }.buttonStyle(.inkLarge)
        Button("แก้ข้อมูลแล้วเขียนใหม่") { withAnimation(.move) { out = nil } }.buttonStyle(.lineLarge)
    }

    @ViewBuilder private func part(_ title: String, _ items: [String]) -> some View {
        if !items.isEmpty { VStack(alignment: .leading, spacing: 6) { Text(title).font(.app(.body, .medium)).foregroundStyle(.ink); Points(items) } }
    }

    private func take(_ o: SmartBriefDraft) {
        var d = draft
        let hooks = o.hookSuggestions.isEmpty ? "" : "\n\nแนวเปิดคลิปที่ลองได้:\n" + o.hookSuggestions.map { "- \($0)" }.joined(separator: "\n")
        d.product = ask.product.trimmingCharacters(in: .whitespacesAndNewlines)
        d.points = ask.points
        if d.title.trimmingCharacters(in: .whitespaces).isEmpty { d.title = o.title }
        d.extra = String((o.body.trimmingCharacters(in: .whitespacesAndNewlines) + hooks).prefix(2000))
        if d.agreementText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { d.agreementText = o.agreementText }
        if !fixedPrice, d.budget == 0, o.recommendedBudgetMin >= 300 { d.budget = o.recommendedBudgetMin }
        use(d, o.complianceWarnings)
        dismiss()
    }
}
