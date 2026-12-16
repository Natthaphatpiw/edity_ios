import SwiftUI

/// Creator Hub belongs to an account. A guest who lands on one of its screens reads what it gives, and signs in.
struct HubGate<Content: View>: View {
    @ViewBuilder var content: Content
    @State private var session = Session.shared
    var body: some View { if session.signedIn { content } else if session.ready { HubIntroScreen() } else { Screen("Creator Hub") { Card { RowSkeleton() } } } }
}

struct HubIntroScreen: View {
    var body: some View {
        Screen("Creator Hub") {
            VStack(alignment: .leading, spacing: 6) {
                Text("ที่ทำงานของครีเอเตอร์").font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text("ตัดคลิปเสร็จแล้ว ส่งให้แบรนด์ตรวจ เก็บเงิน และหางานถัดไปได้จากที่นี่ เริ่มใช้ฟรี").font(.app(.body)).foregroundStyle(.n700)
            }
            .padding(.horizontal, 4).padding(.bottom, 4)
            Card { HubGives(); TextLink("ดูวิธีใช้และราคา") { Router.shared.go(.forCreators) } }
        } bottom: {
            Button("เข้าสู่ระบบเพื่อเริ่มใช้") { Router.shared.signIn() }.buttonStyle(.inkLarge)
        }
    }
}

/// what is inside, in the words used wherever it is introduced
struct HubGives: View {
    private struct Line: Identifiable { let id: String; let icon: DuoIcon; let text: String }
    private let lines = [
        Line(id: "ส่งคลิปให้ตรวจ", icon: .chatCheck, text: "ลูกค้าเปิดลิงก์แล้วปักคอมเมนต์ตามวินาที คลิปมีลายน้ำจนกว่างานจะผ่าน"),
        Line(id: "มีเดียคิท", icon: .user, text: "หน้าเดียวรวมคลิป เรต และปุ่มขอใบเสนอราคา แปะลิงก์ไว้หน้าโปรไฟล์ได้"),
        Line(id: "แพลนเนอร์", icon: .calendar, text: "บทพูดก่อนถ่าย วันโพสต์ และดีลกับแบรนด์ ตั้งแต่ทักมาจนได้เงิน"),
        Line(id: "การเงินและภาษี", icon: .coin, text: "รู้ว่าใครยังไม่จ่าย ออกใบเสนอราคา ใบแจ้งหนี้ และเก็บใบ 50 ทวิ"),
    ]
    var body: some View { Rows(lines) { l in Row(l.icon, l.id, sub: l.text) } }
}
