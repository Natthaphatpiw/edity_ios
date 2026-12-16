import SwiftUI

/// Employer screens belong to an account. A guest who lands on one reads what the area gives, and signs in.
struct EmployerGate<Content: View>: View {
    @ViewBuilder var content: Content
    @State private var session = Session.shared
    var body: some View { if session.signedIn { content } else if session.ready { EmployerIntro() } else { Screen("สำหรับนายจ้าง") { Card { RowSkeleton() } } } }
}

struct EmployerIntro: View {
    private struct Line: Identifiable { let id: String; let icon: DuoIcon; let text: String }
    private var lines: [Line] { [
        Line(id: "ให้ AI ช่วยหา", icon: .search, text: "พิมพ์บรีฟ ได้ครีเอเตอร์ไม่เกิน 5 คน พร้อมเหตุผลและจุดที่ควรเช็ก"),
        Line(id: "ลงประกาศงาน", icon: .megaphone, text: "ครีเอเตอร์ยื่นข้อเสนอพร้อมราคามาให้เลือก ลงประกาศฟรี"),
        Line(id: "จ้างหลายคน", icon: .users, text: "บรีฟเดียวใช้ได้ทั้งแคมเปญ ตามเลขพัสดุ ร่าง และโพสต์ของทุกคนในตารางเดียว"),
        Line(id: "จ่ายผ่าน Safe Pay", icon: .shield, text: "เงินพักไว้กับ Edity จนงานจบ ค่าบริการ \(pct(Fees.shared.now.buyerPct)) ของค่าจ้าง"),
    ] }
    private struct Sample: Identifiable { let id: String; let state: String; let tone: Tag.Tone }
    private let samples = [
        Sample(id: "ครีเอเตอร์ ก", state: "ส่งร่างแล้ว รอคุณตรวจ", tone: .sky),
        Sample(id: "ครีเอเตอร์ ข", state: "ได้รับสินค้าแล้ว กำลังถ่าย", tone: .plain),
        Sample(id: "ครีเอเตอร์ ค", state: "รอตอบรับคำชวน", tone: .plain),
        Sample(id: "ครีเอเตอร์ ง", state: "โพสต์แล้ว งานจบ", tone: .good),
    ]

    var body: some View {
        Screen("สำหรับนายจ้าง") {
            VStack(alignment: .leading, spacing: 6) {
                Text("หาครีเอเตอร์ที่เหมาะกับสินค้าของคุณ").font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text("บอกว่าขายอะไรและอยากได้คลิปแบบไหน แล้วเลือกคนทำ ตรวจร่าง และจ่ายเงินได้ในที่เดียว").font(.app(.body)).foregroundStyle(.n700)
            }
            .padding(.horizontal, 4).padding(.bottom, 4)
            Card {
                HStack { Text("แคมเปญสบู่สมุนไพร").font(.app(.heading, .semibold)).foregroundStyle(.ink); Spacer(); SampleTag() }
                Note("สบู่สมุนไพร ผิวแพ้ง่าย รีวิวใช้จริง 7 วัน ห้ามพูดว่ารักษาสิว")
                Rows(samples) { s in
                    Flow(spacing: 10) { Text(s.id).font(.app(.body, .medium)).foregroundStyle(.ink); Tag(s.state, s.tone) }.padding(.vertical, 11)
                }
            }
            Card {
                Rows(lines) { l in Row(l.icon, l.id, sub: l.text) }
                TextLink("ดูราคาและวิธีทำงาน") { Router.shared.go(.forBrands) }
            }
        } bottom: {
            Button("เข้าสู่ระบบเพื่อเริ่มใช้") { Router.shared.signIn() }.buttonStyle(.inkLarge)
        }
    }
}
