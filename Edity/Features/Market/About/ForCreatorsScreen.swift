import SwiftUI

/// What Edity does for someone who makes clips, from filming to the money, and what it costs.
struct ForCreatorsScreen: View {
    @State private var fees = Fees.shared
    var body: some View {
        AboutScreen(title: "สำหรับครีเอเตอร์", headline: "ถ่ายอย่างเดียว ที่เหลือโยนให้ Edity", lead: "ตัดคลิปตามสไตล์คุณ ส่งลิงก์ให้แบรนด์ตรวจ แล้วตามเก็บเงินให้ครบ ในบัญชีเดียว", how: "หนึ่งคลิป ตั้งแต่ถ่ายจนได้เงิน", steps: [
            ("ถ่าย", "ให้ Edity เขียนบทกับช่วงเปิด 3 แบบ เตือนคำที่เสี่ยงโดนปิดตะกร้า แล้วอ่านจากจอตอนถ่าย"),
            ("ให้ AI ตัด", "ส่งฟุตเทจดิบกับคลิปที่ชอบ ได้คลิปพร้อมซับ เสียง และจังหวะแบบเดียวกัน"),
            ("ส่งให้ตรวจ", "ลูกค้าปักคอมเมนต์ตามวินาที แล้วกดให้ Edity ช่วยแก้ตามคอมเมนต์"),
            ("เก็บเงิน", "ออกใบเสนอราคาและใบแจ้งหนี้ รู้ว่าใครค้างจ่ายเกิน 15 วัน พร้อมข้อความทวง"),
            ("ได้งานต่อ", "มีเดียคิทโชว์คลิปกับเรต คลิปเดิมแตกเป็น 3 แบบเปิดไว้ขายแบรนด์ยิงแอด"),
        ]) { c in
            let digital = AppConfig.shared.digitalSales, small = c.creditPacks.min { $0.priceThb < $1.priceThb }
            Card(spacing: 0) {
                PriceRow(name: "ฟรี", price: Fmt.baht(0), what: "คลังวิดีโอ ลิงก์ตรวจงาน มีเดียคิท และแพลนเนอร์ มีคนจ้างผ่าน Edity ค่าบริการ \(pct(fees.now.creatorPct)) ของค่าจ้าง") { Router.shared.go(to: .me) }
                if digital, let small { Hairline(); PriceRow(name: "เติมเครดิต AI", price: "เริ่ม \(Fmt.baht(small.priceThb))", what: "\(Fmt.number(small.credits)) เครดิต จ่ายผ่าน PromptPay ใช้เฉพาะตอนให้ AI ทำงาน") { Router.shared.needAccount { Router.shared.sheet = .topUp } } }
            }
            if digital {
                Card(.sky) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pro").font(.app(.body, .medium)).foregroundStyle(.ink)
                        Text("\(Fmt.baht(c.proPlan.priceThb)) \(Text("ต่อ 30 วัน").font(.app(.body)).foregroundStyle(.n700))").font(.app(.title, .semibold)).foregroundStyle(.ink)
                    }
                    Points(["\(Fmt.number(c.proPlan.monthlyCredits)) เครดิต AI ทุกเดือน", "คลัง \(Fmt.bytes(c.proPlan.storageBytes))", "เอกสารการเงินและภาษี", "ค่าบริการเหลือ \(pct(c.proPlan.creatorFeePct ?? fees.now.creatorProPct))"])
                    Button("เทียบแพ็กเกจ") { Router.shared.go(.hubPlan) }.buttonStyle(.lineLarge)
                }
            }
        } bottom: {
            Button("ตัดคลิปแรก") { Router.shared.go(to: .edity) }.buttonStyle(.inkLarge)
            Button("เปิด Creator Hub") { Router.shared.go(to: .me) }.buttonStyle(.lineLarge)
        }
        .task { await fees.load() }
    }
}
