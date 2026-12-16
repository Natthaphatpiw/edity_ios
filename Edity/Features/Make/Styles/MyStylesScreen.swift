import SwiftUI

/// The styles kept from sample clips or taken from others: use one, rename, delete, or share.
struct MyStylesScreen: View {
    @State private var memory = Loader<CreatorMemory> { try await API.get("/v1/me/memory") }
    @State private var session = Session.shared
    @State private var sharing = false

    var body: some View {
        Screen("สไตล์ของฉัน", refresh: { await memory.load() }) {
            if session.signedIn { Load(memory) { content($0) } skeleton: { CardBones(count: 2, height: 220) } }
            else { EmptyNote(.sliders, "เข้าสู่ระบบก่อน", "สไตล์ที่ Edity จำไว้ผูกกับบัญชีของคุณ", button: "เข้าสู่ระบบหรือสมัครฟรี") { Router.shared.signIn() } }
        }
        .sheet(isPresented: $sharing) { PackForm(pack: nil) { await memory.load() }.inSheet() }
    }

    @ViewBuilder private func content(_ m: CreatorMemory) -> some View {
        if !m.enabled { Note("ความจำปิดอยู่ Edity จะไม่ใช้สไตล์เหล่านี้ตอนตัดคลิป เปิดได้ที่ สิ่งที่ AI จำ") }
        if !m.styles.isEmpty {
            Card(.sky) {
                CardHead("ตัดคลิปด้วยสไตล์นี้")
                ChipWrap { ForEach(m.styles) { s in Button(s.name) { Router.shared.openStudio(StudioStart(mode: .reference, style: s)) }.buttonStyle(.line).disabled(!m.enabled) } }
            }
        }
        StylesCard(styles: m.styles) { method, id, body in
            do { let new: CreatorMemory = try await API.send(method, "/v1/me/memory/styles/\(id)", body); withAnimation(.move) { memory.set(new) }; await CutDesk.shared.loadMemory() } catch { Problem.show(error) }
        }
        Card(padding: 0) {
            VStack(spacing: 0) {
                Row(.layers, "ดูสไตล์ของครีเอเตอร์คนอื่น") { Router.shared.go(.stylePacks) }
                if m.styles.contains(where: { ($0.packId ?? "").isEmpty }) { Hairline(); Row(.send, AppConfig.shared.digitalSales ? "แบ่งปันหรือขายสไตล์" : "แบ่งปันสไตล์") { sharing = true } }
            }
            .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
        }
    }
}
