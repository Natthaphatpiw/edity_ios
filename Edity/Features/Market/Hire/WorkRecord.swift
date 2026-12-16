import SwiftUI

/// How this creator has worked so far; `person` names them first, for a page that is about something else.
struct WorkRecord: View {
    let creator: CreatorProfile
    var person = false

    var body: some View {
        let c = creator, known = c.demo || c.completedOrders > 0
        Card {
            if person {
                Button { Router.shared.go(.creator(c.handle)) } label: {
                    HStack(spacing: 14) {
                        Avatar(c.name, image: c.avatar, size: 52)
                        VStack(alignment: .leading, spacing: 2) { PersonName(c.name, verified: c.verified, demo: c.demo, step: .lead); FactLine("@\(c.handle)", c.city) }.frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(RowPress()).accessibilityHint("ดูโปรไฟล์และผลงานทั้งหมด")
            } else { CardHead("การทำงานบน Edity") }
            if let s = c.score {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) { Text("Edity Score").font(.app(.small)).foregroundStyle(.ink2); Text("\(Int(s))").font(.app(.title, .semibold)).foregroundStyle(.ink); Text("/100").font(.app(.small)).foregroundStyle(.ink2) }.monospacedDigit()
                    Text("คิดจากรีวิว การส่งตรงเวลา และจำนวนงานที่จบบน Edity").font(.app(.small)).foregroundStyle(.ink2)
                }
            }
            if known {
                VStack(spacing: 0) {
                    if c.responseHours > 0 { Pair("ตอบกลับใน", "ราว \(Int(c.responseHours)) ชม.") }
                    Pair("ส่งงานตรงเวลา", "\(Int(c.onTimePct))%")
                    Pair("งานที่เสร็จ", "\(Int(c.completedOrders)) งาน")
                    Pair("ลูกค้าจ้างซ้ำ", "\(Int(c.repeatClients)) ราย")
                }
                if person, c.demo { Text("ตัวเลขของโปรไฟล์ตัวอย่าง").font(.app(.small)).foregroundStyle(.ink2) }
            } else {
                Text(person ? "ยังไม่มีงานที่ทำผ่าน Edity ดูผลงานและช่องจริงในโปรไฟล์ประกอบการตัดสินใจ" : "ยังไม่มีงานที่ทำผ่าน Edity ดูผลงานและช่องจริงประกอบการตัดสินใจ").font(.app(.small)).foregroundStyle(.ink2)
            }
        }
    }
}
