import SwiftUI

// What the clip has to follow, what the brand may do with it, and the money.

struct JobRulesPart: View {
    @Bindable var d: JobDraft
    private let lengths = [(0, "แล้วแต่ครีเอเตอร์"), (15, "15 วินาที"), (30, "30 วินาที"), (45, "45 วินาที"), (60, "60 วินาที"), (90, "90 วินาที")]
    var body: some View {
        FormCard("กติกาของคลิป", sub: "ครีเอเตอร์จะเห็นเป็นรายการเช็กก่อนส่งร่าง ยิ่งชัดยิ่งแก้น้อยรอบ") {
            TextInput("คำหรือคำอ้างที่ห้ามพูด (ไม่บังคับ)", text: $d.f.bannedClaims, prompt: "ห้ามบอกว่ารักษาสิว\nห้ามเทียบกับแบรนด์อื่น", help: "บรรทัดละ 1 ข้อ", lines: 3...8)
            TextInput("สิ่งที่ต้องเห็นในคลิป (ไม่บังคับ)", text: $d.f.mustShow, prompt: "เช่น ฉลากหน้าขวด และตอนทาจริง", lines: 1...3, limit: 300)
            Field("ความยาวคลิป") { ChipWrap { ForEach(lengths, id: \.0) { l in Chip(l.1, on: d.f.lengthSec == l.0) { d.f.lengthSec = l.0 } } } }
            VStack(spacing: 4) { SwitchRow(Wish.threeHooks, sub: Wish.threeHooksSub, on: $d.f.threeHooks); SwitchRow(Wish.evergreen, sub: Wish.evergreenSub, on: $d.f.evergreen) }
        }
    }
}

struct JobRightsPart: View {
    @Bindable var d: JobDraft
    @State private var fees = Fees.shared
    var body: some View {
        FormCard("สิทธิ์ใช้คลิป") {
            AdRightsPicker(days: $d.f.adDays, help: d.f.goal == .ugcAds && d.f.adDays == 0 ? "งานนี้เป็นคลิปไว้ยิงแอด เลือกระยะเวลาไว้ด้วย" : "ครีเอเตอร์จะคิดราคารวมสิทธิ์นี้")
            TextInput("ใช้ที่อื่นด้วยไหม (ไม่บังคับ)", text: $d.f.usageRights, prompt: "เช่น ลงเพจร้านและหน้าสินค้า", limit: 120)
            SwitchRow("ขอไฟล์โปรเจกต์ด้วย +\(Fmt.baht(fees.now.editableHandoffThb)) ต่อคน", sub: "เปิดใน Edity แล้วแก้ข้อความ ราคา หรือช่วงเปิดคลิปเองได้ โดยไม่ต้องถ่ายใหม่", on: $d.f.editableHandoff)
        }
    }
}

/// how long the brand may run the clip as an ad
struct AdRightsPicker: View {
    @Binding var days: Double
    var help: String?
    var body: some View {
        Field("แบรนด์นำคลิปไปยิงแอดได้นานแค่ไหน", help: help) { ChipWrap { ForEach(adRightsDays, id: \.0) { o in Chip(o.1, on: days == o.0) { days = o.0 } } } }
    }
}

struct JobBudgetPart: View {
    @Bindable var d: JobDraft
    @State private var leftBudget = false

    private var help: String {
        switch d.f.dealType {
        case .affiliate: "ถ้าจ่ายเฉพาะค่าคอม ใส่ 0 ได้ แล้วบอกอัตราค่าคอมในรายละเอียด"
        case .barter: "ถ้าให้เฉพาะสินค้า ใส่ 0 ได้"
        case .retainer: "ค่าจ้างต่อเดือน ต่อครีเอเตอร์ 1 คน"
        default: "ค่าจ้างต่อครีเอเตอร์ 1 คน ครีเอเตอร์จะเสนอราคาในช่วงนี้"
        }
    }
    private var rush: Binding<Bool> { Binding { d.f.due.map { $0 <= JobDraft.day(2) } ?? false } set: { d.f.due = JobDraft.day($0 ? 2 : 14) } }

    var body: some View {
        FormCard("งบและกำหนดส่ง") {
            if d.f.goal == .organic || d.f.goal == .ugcAds { Segmented([(false, "จ่ายต่อคลิป"), (true, Labels.dealTypes["retainer"])], value: $d.f.monthly) }
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top, spacing: 12) { NumberInput("งบต่ำสุด", value: $d.f.budgetMin, unit: "บาท"); NumberInput("งบสูงสุด", value: $d.f.budgetMax, unit: "บาท") }
                    .leaves($leftBudget, after: [d.f.budgetMin, d.f.budgetMax])
                let wrong = d.bad[.budget] ?? (leftBudget ? d.problems[.budget] : nil)
                Text(wrong ?? help).font(.app(.small)).foregroundStyle(wrong == nil ? .ink2 : .bad)
            }
            .id(JobDraft.Spot.budget)
            coach
            HStack(alignment: .top, spacing: 12) {
                StepInput("รับกี่คน", value: $d.f.creatorsWanted, in: 1...50, unit: "คน")
                NumberInput("ผู้ติดตามขั้นต่ำ", value: $d.f.followerMin, help: d.f.followerMin == 0 ? "ไม่กำหนด" : nil)
            }
            VStack(alignment: .leading, spacing: 7) {
                DayInput("ส่งงานภายใน", day: $d.f.due, from: Fmt.calendar.startOfDay(for: .now), clears: false)
                if let e = d.bad[.due] { Text(e).font(.app(.small)).foregroundStyle(.bad) }
            }
            .id(JobDraft.Spot.due)
            VStack(spacing: 4) {
                SwitchRow("งานด่วน ส่งภายใน 48 ชั่วโมง", sub: "ประกาศจะติดป้ายงานด่วน ครีเอเตอร์อาจเสนอราคาสูงกว่าปกติ", on: rush)
                SwitchRow("ส่งสินค้าให้ครีเอเตอร์", sub: d.f.dealType == .barter ? "งานแลกสินค้าต้องส่งสินค้าให้เสมอ" : "เปิดแล้วกำหนดส่งจะเริ่มนับตอนครีเอเตอร์ได้รับของ", on: $d.f.sendsProduct).disabled(d.f.dealType == .barter)
            }
            TextInput("ข้อตกลงเพิ่มเติม (ไม่บังคับ)", text: $d.f.agreement, prompt: "เช่น ห้ามรับงานแบรนด์คู่แข่งใน 30 วัน", help: "Edity ใส่ข้อตกลงมาตรฐาน 5 ข้อให้แล้ว: สิ่งที่ส่ง กำหนดส่ง รอบแก้ สิทธิ์ยิงแอด และการจ่ายเงิน", lines: 3...10, limit: 3000)
            if let t = d.ai?.agreementText, !t.isEmpty, d.f.agreement.isEmpty { AIAgreement(text: t) { d.f.agreement = String(t.prefix(3000)) } }
        }
    }

    /// what the numbers add up to, and the range the AI suggested for this brief
    @ViewBuilder private var coach: some View {
        let lo = d.ai?.recommendedBudgetMin ?? 0, hi = d.ai?.recommendedBudgetMax ?? 0, suggests = hi > 0 && lo <= hi
        let asks = [d.f.adDays > 0 ? "สิทธิ์ยิงแอด" : nil, d.f.threeHooks ? "ช่วงเปิด 3 แบบ" : nil, d.f.editableHandoff ? "ไฟล์โปรเจกต์" : nil].compactMap { $0 }.joined(separator: " และ ")
        if d.f.top > 0 || suggests {
            VStack(alignment: .leading, spacing: 6) {
                if d.f.top > 0 { Text("จ่ายสูงสุดรวม ") + Text(Fmt.baht(d.most)).font(.app(.small, .semibold)) + Text(" สำหรับ \(Int(d.f.people)) คน รวมค่าบริการ \(pct(d.fee))\(d.f.editableHandoff ? " และไฟล์โปรเจกต์" : "")") }
                if suggests { HStack { Text("AI แนะนำงบต่อคน \(Fmt.baht(lo, hi))"); Spacer(); TextLink("ใช้ช่วงนี้") { d.f.budgetMin = lo; d.f.budgetMax = hi } } }
                if d.f.top > 0, !asks.isEmpty { Text("งานนี้ขอ\(asks)ด้วย ครีเอเตอร์จะคิดราคารวมส่วนนี้").foregroundStyle(.ink2) }
            }
            .font(.app(.small)).foregroundStyle(.ink).monospacedDigit().plate()
        }
    }
}

private struct AIAgreement: View {
    let text: String
    let use: () -> Void
    @State private var open = false
    var body: some View {
        DisclosureGroup(isExpanded: $open) {
            VStack(alignment: .leading, spacing: 10) { Text(text).font(.app(.small)).foregroundStyle(.ink).plate(); Button("ใช้ข้อความนี้", action: use).buttonStyle(.lineSmall) }.padding(.top, 8)
        } label: { Text("ดูข้อตกลงที่ AI ร่างไว้").font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) }.tint(.skyDeep)
    }
}
