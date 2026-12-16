import SwiftUI

/// How hiring works here and what it costs, in one read: for someone who has not hired yet.
struct ForBrandsScreen: View {
    @State private var fees = Fees.shared
    var body: some View {
        AboutScreen(title: "สำหรับแบรนด์", headline: "จ้างครีเอเตอร์รีวิวสินค้าของคุณ", lead: "เล่าว่าขายอะไร Edity ช่วยหาคนที่เหมาะ คุณตรวจร่างก่อนทุกครั้ง แล้วจ่ายเมื่องานเสร็จ", how: "ทำงานกันอย่างไร", steps: [
            ("เล่างาน", "บอกสินค้า จุดขาย และคำที่ห้ามใช้ ให้ AI ช่วยร่างบรีฟได้"),
            ("เลือกคน", "ให้ AI ช่วยหา ค้นเอง หรือลงประกาศรอข้อเสนอ"),
            ("ตรวจร่าง", "ปักความเห็นลงวินาทีที่อยากแก้ ก่อนคลิปจะขึ้นจริง"),
            ("งานจบ เงินจึงออก", "เงินพักไว้ใน Safe Pay ครีเอเตอร์ได้รับเมื่อคุณยืนยัน ถ้าไม่ตอบภายใน \(Int(fees.now.autoApproveHours)) ชม. ระบบยืนยันให้"),
        ]) { c in
            if let free = c.employerPlans.first(where: { $0.id == .free }) {
                Card(.sky, spacing: 4) {
                    Text("จ้างทีละงาน").font(.app(.body, .medium)).foregroundStyle(.ink)
                    Text("ค่าบริการ \(pct(free.buyerFeePct))").font(.app(.title, .semibold)).foregroundStyle(.ink)
                    Text("บวกจากค่าจ้างที่ตกลงกัน ไม่มีค่ารายเดือน").font(.app(.body)).foregroundStyle(.n700)
                }
            }
            Card(spacing: 0) {
                ForEach(c.ugcPacks) { p in
                    if p.id != c.ugcPacks.first?.id { Hairline() }
                    PriceRow(name: p.name, price: Fmt.baht(p.priceThb), what: "\(p.includes.joined(separator: ", ")) รวมค่าบริการแล้ว") { Router.shared.go(.packs) }
                }
                // a plan is sold only where digital goods may be
                if AppConfig.shared.digitalSales {
                    ForEach(c.employerPlans.filter { $0.id != .free }) { p in
                        Hairline()
                        PriceRow(name: p.name, price: Fmt.baht(p.priceThb), per: "ต่อ 30 วัน", what: p.features.joined(separator: ", ")) { Router.shared.go(.employerPlan) }
                    }
                }
            }
        } bottom: {
            Button("หาครีเอเตอร์") { Router.shared.go(.employerFind) }.buttonStyle(.inkLarge)
            Button("ลงประกาศงานฟรี") { Router.shared.go(.jobNew) }.buttonStyle(.lineLarge)
        }
        .task { await fees.load() }
    }
}
