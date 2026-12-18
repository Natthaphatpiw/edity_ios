import SwiftUI

/// Everything about the account itself, grouped: who you are, how you get in, what Edity keeps, the papers, the way out.
struct SettingsScreen: View {
    @State private var session = Session.shared
    @State private var leaving = false

    var body: some View {
        Screen("ตั้งค่าบัญชี") {
            if let u = session.user {
                HStack(spacing: 14) {
                    Avatar(u.name, image: u.image, size: 60)
                    VStack(alignment: .leading, spacing: 1) { Text(u.name).font(.app(.heading, .semibold)).foregroundStyle(.ink); Text(u.email).font(.app(.small)).foregroundStyle(.n700) }.lineLimit(1)
                }
                .padding(.horizontal, 4).accessibilityElement(children: .combine)
                group("โปรไฟล์") {
                    line(.user, "รูปและชื่อที่แสดง", u.name, .accountName)
                    Hairline()
                    line(.send, "อีเมล", u.email, .accountEmail)
                }
                group("การเข้าสู่ระบบ") {
                    line(.shield, "รหัสผ่าน", nil, .accountPassword)
                    Hairline()
                    line(.screen, "อุปกรณ์ที่เข้าสู่ระบบอยู่", nil, .accountDevices)
                    Hairline()
                    line(.link, "วิธีเข้าสู่ระบบที่เชื่อมไว้", nil, .accountLinks)
                }
                group("การแจ้งเตือน") { PushSettings() }
                group("ความเป็นส่วนตัว") { line(.users, "คนที่บล็อกไว้", nil, .accountBlocked) }
                group("Edity ของคุณ") {
                    line(.wallet, "เครดิต", creditLabel(u), .credits)
                    Hairline()
                    line(.bolt, "สิ่งที่ AI จำเกี่ยวกับคุณ", nil, .memory)
                    Hairline()
                    line(.templates, "เทมเพลตของฉัน", nil, .myTemplates)
                }
            } else if session.ready {
                EmptyNote(.user, "ยังไม่ได้เข้าสู่ระบบ", button: "เข้าสู่ระบบ") { Router.shared.signIn() }
            }
            group("เกี่ยวกับ Edity") {
                line(.receipt, "ข้อตกลงการใช้งาน", nil, .terms)
                Hairline()
                line(.card, "นโยบายความเป็นส่วนตัว", nil, .privacy)
                Hairline()
                line(.help, "ช่วยเหลือและติดต่อ", "รุ่น \(API.version)", .support)
            }
            if session.signedIn {
                Button("ออกจากระบบ") { leaving = true }.buttonStyle(.lineLarge)
                Button("ลบบัญชี") { Router.shared.go(.accountDelete) }.font(.app(.body, .medium)).foregroundStyle(.bad).buttonStyle(Press()).frame(maxWidth: .infinity, minHeight: Metrics.touch)
            }
        }
        .confirmationDialog("ออกจากระบบเครื่องนี้?", isPresented: $leaving, titleVisibility: .visible) {
            Button("ออกจากระบบ", role: .destructive) { Task { await session.signOut(); Router.shared.leave() } }
            Button("ยกเลิก", role: .cancel) {}
        }
    }

    private func group(_ title: String, @ViewBuilder _ lines: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.app(.label, .medium)).foregroundStyle(.n700).padding(.horizontal, 6).accessibilityAddTraits(.isHeader)
            Card(padding: 0) { VStack(spacing: 0) { lines() }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) }
        }
    }
    private func line(_ icon: DuoIcon, _ title: String, _ value: String?, _ to: Route) -> some View { Row(icon, title, sub: value, action: { Router.shared.go(to) }) }
}
