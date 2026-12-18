import SwiftUI

struct CampaignProductStep: View {
    @Binding var d: CampaignDraft
    let errors: [CampaignDraft.Part: String]
    /// what is wrong right now, whether it was said or not
    let problems: [CampaignDraft.Part: String]
    var focus: FocusState<CampaignDraft.Part?>.Binding
    let packed: Bool
    let agency: Bool
    let intro: String

    var body: some View {
        Text(intro).font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
        FormCard("อยากได้งานแบบไหน") {
            TextInput("ชื่อสินค้า", text: $d.product, prompt: "เช่น สบู่สมุนไพรบ้านสวน", error: errors[.product], limit: 120) { problems[.product] }.focused(focus, equals: .product)
            TextInput("ชื่อแคมเปญ", text: $d.title, prompt: "เช่น รีวิวสบู่สมุนไพร ใช้จริง 7 วัน", help: "ครีเอเตอร์เห็นชื่อนี้ในคำชวนและบนบอร์ดงาน", error: errors[.title], limit: 120) { problems[.title] }.focused(focus, equals: .title)
            if agency { TextInput("แบรนด์ของลูกค้า", text: $d.brandName, help: "ไม่บังคับ ขึ้นแทนชื่อคุณในแคมเปญนี้ เว้นว่างไว้จะใช้ชื่อในข้อมูลนายจ้าง", limit: 60) }
            if !packed {
                Field("รูปแบบงาน") {
                    VStack(spacing: 10) {
                        ForEach(Labels.campaignGoals.items) { g in OptionBox(title: g.label, text: goalHelp[g.id], on: d.goal.rawValue == g.id) { d.goal = CampaignGoal(rawValue: g.id) } }
                    }
                }
            }
            MenuInput("หมวดสินค้า", productCategories.items.map { (MarketCategory(rawValue: $0.id), $0.label) }, value: $d.category)
            Field("ช่องทาง", help: "เลือกได้ไม่เกิน 4", error: errors[.platforms]) { ChipPicks(Labels.platforms, picked: $d.platforms, max: 4) }
        }
    }
}

struct CampaignBriefStep: View {
    @Binding var d: CampaignDraft
    let errors: [CampaignDraft.Part: String]
    /// what is wrong right now, whether it was said or not
    let problems: [CampaignDraft.Part: String]
    var focus: FocusState<CampaignDraft.Part?>.Binding
    @Binding var warnings: [String]
    let fixedPrice: Bool
    @State private var writing = false
    @State private var ask = SmartAsk()

    var body: some View {
        FormCard("บอกครีเอเตอร์ว่าต้องทำอะไร", sub: "บรีฟนี้ตามไปถึงห้องงานของครีเอเตอร์ทุกคน เขียนสั้นและเจาะจงได้ผลกว่าเขียนยาว") {
            HStack(spacing: 14) {
                Button("ให้ AI ร่างให้") { focus.wrappedValue = nil; ask.take(d); writing = true }.buttonStyle(.skyPill)
                Text("หรือกรอกเองด้านล่าง").font(.app(.small)).foregroundStyle(.ink2)
            }
            if !warnings.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("AI เตือนเรื่องที่ควรระวัง").font(.app(.small, .medium)).foregroundStyle(.ink)
                    Points(warnings, step: .small)
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.warnTint, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
            }
            TextInput("จุดขายที่ต้องพูด", text: $d.points, prompt: "ไม่มีน้ำหอม\nก้อนหนึ่งใช้ได้ราวหนึ่งเดือน", help: "บรรทัดละข้อ เรียงจากสำคัญที่สุด", error: errors[.points], lines: 4...10, limit: 2000) { problems[.points] }.focused(focus, equals: .points)
            TextInput("คำหรือคำอ้างที่ห้ามใช้", text: $d.banned, prompt: "รักษาสิว\nขาวใน 7 วัน", help: "ไม่บังคับ บรรทัดละข้อ โดยเฉพาะสินค้าที่ อย. ดูแล", lines: 3...8, limit: 2000)
            TextInput("ต้องเห็นอะไรในคลิป", text: $d.mustShow, prompt: "เช่น ฉลากหน้ากล่อง และเนื้อสบู่ตอนขึ้นฟอง", help: "ไม่บังคับ", lines: 1...3, limit: 300)
            NumberInput("ความยาวคลิป", value: $d.lengthSec, unit: "วินาที", help: "ไม่บังคับ เว้นว่างไว้ให้ครีเอเตอร์เลือกเอง")
            TextInput("รายละเอียดอื่น", text: $d.extra, prompt: "โทนคลิป ตัวอย่างที่ชอบ หรือสิ่งที่อยากให้เลี่ยง", help: "ไม่บังคับ", lines: 4...12, limit: 2000)
            VStack(spacing: 0) {
                SwitchRow("ใช้ได้นาน", sub: "ไม่พูดถึงโปรโมชันหรือวันที่ คลิปจะได้ไม่หมดอายุ", on: $d.evergreen)
                Hairline()
                SwitchRow("ขอแบบเปิดคลิป 3 แบบ", sub: "เรื่องเดียวกัน เปิด 3 แบบ รวม 3 ไฟล์ เอาไว้ลองว่าแบบไหนคนหยุดดู", on: $d.threeHooks)
            }
        }
        .sheet(isPresented: $writing) { SmartBriefSheet(ask: $ask, draft: d, fixedPrice: fixedPrice) { next, found in d = next; warnings = found } }
    }
}

struct CampaignMoneyStep: View {
    @Binding var d: CampaignDraft
    let errors: [CampaignDraft.Part: String]
    /// what is wrong right now, whether it was said or not
    let problems: [CampaignDraft.Part: String]
    var focus: FocusState<CampaignDraft.Part?>.Binding
    let plan: EmployerPlanInfo
    /// people the plan allows for one campaign
    let most: Double
    let packed: Bool
    let isNew: Bool
    @State private var fees = Fees.shared

    var body: some View {
        FormCard("ค่าจ้าง สิทธิ์ และเวลา") {
            if !packed {
                NumberInput(d.goal == .barter ? "เงินเพิ่มต่อคน" : "ค่าจ้างต่อคน", value: $d.budget, unit: "บาท", help: (d.goal == .barter ? "ไม่บังคับ " : "") + "ครีเอเตอร์เสนอราคาอื่นได้ คุณเลือกว่าจะจ้างใคร", error: errors[.budget]) { problems[.budget] }.focused(focus, equals: .budget)
                StepInput("อยากได้กี่คน", value: $d.wanted, in: 1...max(1, most), unit: "คน", help: "แพ็กเกจ\(plan.name)ได้ไม่เกิน \(Int(plan.maxCreatorsPerCampaign)) คน", error: errors[.wanted])
                Field("สิทธิ์เอาคลิปไปยิงแอด", help: "เขียนลงข้อตกลงของทุกงานให้เอง ครีเอเตอร์มักคิดค่าจ้างเพิ่มตามจำนวนวัน") {
                    ChipWrap { ForEach(adRightsDays, id: \.0) { days, label in Chip(label, on: d.sparkAdsDays == days) { d.sparkAdsDays = days } } }
                }
                SwitchRow("ขอไฟล์โปรเจกต์ไปแก้ต่อ", sub: "\(Fmt.baht(fees.now.editableHandoffThb)) ต่อคน เปิดใน Edity แล้วเปลี่ยนข้อความหรือตัดใหม่เองได้", on: $d.editableHandoff)
            }
            StepInput("ส่งร่างแรกภายใน", value: $d.days, in: 1...60, unit: "วัน", help: d.sendsProduct ? "นับจากวันที่ครีเอเตอร์ได้รับสินค้า" : "นับจากวันที่เริ่มงาน", error: errors[.days])
            SwitchRow("ส่งสินค้าให้ครีเอเตอร์", sub: "ใส่เลขพัสดุของแต่ละคนได้ในหน้าแคมเปญหลังจ้าง", on: $d.sendsProduct)
            TextInput("ข้อตกลงเพิ่มเติม", text: $d.agreementText, prompt: "เช่น ไม่ต้องคืนสินค้า", help: "ไม่บังคับ รอบแก้ การจ่ายเงิน และสิทธิ์ยิงแอดมีในข้อตกลงมาตรฐานแล้ว", lines: 3...10, limit: 3000)
            if isNew { SwitchRow("เปิดรับสมัครบนบอร์ดงานด้วย", sub: "ครีเอเตอร์ที่สนใจยื่นเข้ามาเอง ไม่มีค่าลงประกาศ ปิดรับเมื่อไรก็ได้", on: $d.publish) }
        }
    }
}

/// what it will cost, before it is made
struct CampaignSummary: View {
    let d: CampaignDraft
    let plan: EmployerPlanInfo
    let pack: UgcPackDef?
    let clips: Double?

    var body: some View {
        let name = d.title.trimmingCharacters(in: .whitespaces), cost = CampaignCost(d.budget, handoff: d.editableHandoff, feePct: plan.buyerFeePct)
        Card(.sky) {
            Text(name.isEmpty ? "แคมเปญของคุณ" : name).font(.app(.heading, .semibold)).foregroundStyle(name.isEmpty ? .ink2 : .ink).lineLimit(3)
            VStack(spacing: 0) {
                Pair("รูปแบบงาน", Labels.campaignGoals[d.goal])
                if let pack {
                    Pair("จำนวนคลิป", "\(Int(clips ?? pack.clips)) คลิป")
                    Pair("ครีเอเตอร์ได้รับข้อเสนอ", "\(Fmt.baht(pack.creatorThb)) ต่อคลิป")
                    Pair("สิทธิ์ยิงแอด", adDaysLabel(pack.adDays))
                    Pair("ไฟล์โปรเจกต์ไปแก้ต่อ", pack.editableHandoff ? "ได้" : "ไม่รวม")
                } else {
                    Pair("อยากได้กี่คน", "\(Int(d.wanted)) คน")
                    Pair(d.goal == .barter ? "เงินเพิ่มต่อคน" : "ค่าจ้างต่อคน", d.budget > 0 ? Fmt.baht(d.budget) : d.goal == .barter ? "ไม่มี" : "ยังไม่ได้ใส่")
                    if d.budget > 0 {
                        if cost.handoff > 0 { Pair("ไฟล์โปรเจกต์", Fmt.baht(cost.handoff)) }
                        Pair("ค่าบริการ \(pct(plan.buyerFeePct))", Fmt.baht(cost.fee))
                        Hairline().padding(.vertical, 6)
                        Pair("คุณจ่ายต่อคน", Fmt.baht(cost.total), strong: true)
                    }
                }
            }
            if pack == nil, d.budget > 0, d.wanted > 1 {
                Text("ถ้าจ้างครบ \(Int(d.wanted)) คน ประมาณ \(Fmt.baht(cost.total * d.wanted)) จ่ายเฉพาะคนที่กดจ้างจริง ครีเอเตอร์อาจเสนอราคาอื่นมาได้").font(.app(.small)).foregroundStyle(.n700).monospacedDigit()
            }
        }
    }
}
