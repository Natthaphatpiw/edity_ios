import SwiftUI

// What the job is about: its kind, the product, the post itself.

struct JobGoalPart: View {
    let d: JobDraft
    var body: some View {
        FormCard("อยากได้งานแบบไหน") {
            VStack(spacing: 10) { ForEach(Labels.jobGoal.items) { g in OptionBox(title: g.label, text: Labels.jobGoalSub[g.id], on: d.f.goal.rawValue == g.id) { withAnimation(.move) { d.pick(CampaignGoal(rawValue: g.id)) } } } }
        }
    }
}

struct JobProductPart: View {
    @Bindable var d: JobDraft
    /// what is sold, without the two kinds of work that are not a product
    private let categories = Labels.marketCategories.items.filter { !["ugc", "live"].contains($0.id) }.map { (MarketCategory(rawValue: $0.id), $0.label) }

    var body: some View {
        FormCard("สินค้า") {
            if let e = d.employer {
                HStack { (Text("ลงในชื่อ ").foregroundStyle(.ink2) + Text(e.name).foregroundStyle(.ink)).font(.app(.body, .medium)); Spacer(); TextLink("แก้ไข") { Router.shared.go(.employerProfile) } }
            } else {
                TextInput("ชื่อร้านหรือแบรนด์", text: $d.f.brandName, help: "ครีเอเตอร์เห็นชื่อนี้บนประกาศ ครั้งต่อไปจะใช้ชื่อเดียวกัน", error: d.bad[.brandName], limit: 60) { d.problems[.brandName] }.textContentType(.organizationName).id(JobDraft.Spot.brandName)
            }
            TextInput("ชื่อสินค้าหรือบริการ", text: $d.f.product, prompt: "เช่น เซรั่มวิตามินซี 30 มล.", error: d.bad[.product], limit: 120) { d.problems[.product] }.id(JobDraft.Spot.product)
            MenuInput("หมวดสินค้า", categories, value: $d.f.category)
            TextInput("จุดขายที่อยากให้พูด (ไม่บังคับ)", text: $d.f.sellingPoints, prompt: "ซึมไว ไม่เหนียว\nผิวแพ้ง่ายใช้ได้", help: "บรรทัดละ 1 ข้อ เรียงจากสำคัญที่สุด", lines: 3...8)
            ComplianceHints(text: d.f.product + "\n" + d.f.sellingPoints)
            VStack(alignment: .leading, spacing: 8) {
                ActionButton("ให้ AI เขียนประกาศให้", busy: "กำลังเขียนประกาศ", style: .skyPill) { try await d.write() }
                Text("เขียนหัวข้อ รายละเอียด และสิ่งที่ต้องส่งจากข้อมูลด้านบน ใช้เครดิตตามจริง แก้ก่อนลงประกาศได้ทุกช่อง").font(.app(.small)).foregroundStyle(.ink2)
            }
            if let ai = d.ai {
                VStack(alignment: .leading, spacing: 8) {
                    Text("เขียนให้แล้ว อ่านและแก้ด้านล่างก่อนลงประกาศ").font(.app(.small, .medium)).foregroundStyle(.ink)
                    if !ai.complianceWarnings.isEmpty { Points(ai.complianceWarnings, step: .small) }
                    if d.before != nil { TextLink("เอาที่ฉันเขียนไว้กลับมา") { d.undo() }.padding(.vertical, 6) }
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
            }
        }
    }
}

struct JobWordsPart: View {
    @Bindable var d: JobDraft
    var body: some View {
        FormCard("ประกาศ") {
            TextInput("หัวข้องาน", text: $d.f.title, prompt: "เช่น หาครีเอเตอร์รีวิวเซรั่มวิตามินซี สายผิวแพ้ง่าย", error: d.bad[.title], lines: 1...3, limit: 100) { d.problems[.title] }.id(JobDraft.Spot.title)
            TextInput("รายละเอียด", text: $d.f.body, prompt: "อยากให้ใครดู อยากได้คลิปแนวไหน โทนแบบไหน", error: d.bad[.body], lines: 5...14, limit: 1500) { d.problems[.body] }.id(JobDraft.Spot.body)
            ComplianceHints(text: d.f.title + "\n" + d.f.body)
            TextInput("สิ่งที่ต้องส่ง", text: $d.f.deliverables, help: "บรรทัดละ 1 ข้อ ไม่เกิน 8 ข้อ ใช้เป็นข้อตกลงและรายการตรวจตอนส่งร่าง", error: d.bad[.deliverables], lines: 2...8) { d.problems[.deliverables] }.id(JobDraft.Spot.deliverables)
            Field(d.f.goal == .ugcAds ? "จะเอาคลิปไปใช้ที่ไหน" : "ให้ลงช่องทางไหน", error: d.bad[.platforms]) { ChipPicks(Labels.platforms, picked: $d.f.platforms, max: 4) }.id(JobDraft.Spot.platforms)
            TextInput("ลิงก์คลิปตัวอย่าง (ไม่บังคับ)", text: $d.f.referenceUrl, prompt: "วางลิงก์จาก TikTok, Instagram หรือ YouTube", help: "คลิปแนวที่อยากได้ ช่วยให้เข้าใจตรงกันเร็วขึ้น", error: d.bad[.referenceUrl], limit: 300) { d.problems[.referenceUrl] }.keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled().id(JobDraft.Spot.referenceUrl)
        }
    }
}
