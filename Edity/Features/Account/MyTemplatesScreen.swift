import SwiftUI

/// Templates this person made, unlocked or kept, with what the paid ones earned.
struct MyTemplatesScreen: View {
    private enum Side: Hashable { case made, bought, saved }
    private struct Mine: Decodable { var made: [ClipTemplate]; var saved: [ClipTemplate]; var bought: [ClipTemplate]; var earnings: Double }
    @State private var mine = Loader<Mine> { try await API.get("/v1/templates/mine") }
    @State private var side = Side.made
    @State private var deleting: ClipTemplate?

    var body: some View {
        Screen("เทมเพลตของฉัน", wide: true, refresh: { await mine.load() }) {
            Load(mine) { m in content(m) } skeleton: { CardBones(count: 3, height: 120) }
        } trailing: { RoundButton("plus", "สร้างเทมเพลตใหม่", ink: true) { Router.shared.go(.templateNew) } }
        .confirmationDialog("ลบเทมเพลต \(deleting?.title ?? "")?", isPresented: Binding { deleting != nil } set: { if !$0 { deleting = nil } }, titleVisibility: .visible, presenting: deleting) { t in
            Button("ลบเทมเพลต", role: .destructive) { Task { do { try await API.tell("DELETE", "/v1/templates/\(t.id)"); Toast.show("ลบเทมเพลตแล้ว"); await mine.load() } catch { Problem.show(error) } } }
            Button("ไม่ลบ", role: .cancel) {}
        } message: { _ in Text("ลบแล้วเอากลับมาไม่ได้ ถ้าแค่ไม่อยากให้คนอื่นเห็น ให้เลิกเผยแพร่แทน") }
    }

    @ViewBuilder private func content(_ m: Mine) -> some View {
        if m.made.isEmpty, m.bought.isEmpty, m.saved.isEmpty {
            EmptyNote(.templates, "ยังไม่มีเทมเพลตในบัญชีนี้", "กดบันทึกไว้จากหน้าเทมเพลต หรือสร้างจากไอเดียของคุณ แล้วจะรวมอยู่ที่นี่", button: "ดูเทมเพลต") { Router.shared.go(.templates(category: nil)) }
        } else {
            if m.earnings > 0 { Card(.sky) { Pair("ส่วนแบ่งจากเทมเพลตพรีเมียม", Fmt.baht(m.earnings), strong: true) }.reading() }
            Segmented([(.made, "ที่ฉันสร้าง"), (.bought, "ปลดล็อกไว้"), (.saved, "บันทึกไว้")], value: $side).reading()
            switch side {
            case .made: if m.made.isEmpty { none("ยังไม่ได้สร้างเทมเพลต", "เล่าไอเดีย แล้วให้ AI ช่วยวางให้", "สร้างเทมเพลตใหม่") { Router.shared.go(.templateNew) } } else { Card(padding: 0) { Rows(m.made) { own($0) }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) }.reading() }
            case .bought: tiles(m.bought, owned: true, "ยังไม่มีเทมเพลตที่ปลดล็อก")
            case .saved: tiles(m.saved, owned: false, "ยังไม่มีเทมเพลตที่บันทึกไว้")
            }
        }
    }

    private func none(_ title: String, _ text: String?, _ button: String, _ go: @escaping () -> Void) -> some View { EmptyNote(.templates, title, text, button: button, action: go) }

    @ViewBuilder private func tiles(_ items: [ClipTemplate], owned: Bool, _ empty: String) -> some View {
        if items.isEmpty { none(empty, nil, "ดูเทมเพลต") { Router.shared.go(.templates(category: nil)) } }
        else { TileGrid(row: 18) { ForEach(items) { TemplateTile(template: $0, owned: owned) } } }
    }

    /// one of their own: how it is doing, and the menu to publish, take back or delete it
    private func own(_ t: ClipTemplate) -> some View {
        let live = t.status == "published"
        return HStack(spacing: 14) {
            Button { Router.shared.go(.template(t.id)) } label: {
                HStack(spacing: 14) {
                    Picture(t.cover).opacity(t.removed ? 0.6 : 1).frame(width: 54, height: 96).background(t.removed ? .white : .ink).clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(t.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                        FactLine(t.price > 0 ? Fmt.baht(t.price) : "ฟรี", "ใช้แล้ว \(Fmt.count(t.uses)) ครั้ง")
                        if t.removed { RemovedTag() } else { Tag(live ? "เผยแพร่อยู่" : "ฉบับร่าง", live ? .good : .plain) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .multilineTextAlignment(.leading).contentShape(.rect)
            }
            .buttonStyle(RowPress())
            Menu {
                // what the team took down can still be deleted, nothing else
                if !t.removed { Button(live ? "เลิกเผยแพร่" : "เผยแพร่", systemImage: live ? "eye.slash" : "eye") { Task { await publish(t, !live) } } }
                Button("ลบเทมเพลต", systemImage: "trash", role: .destructive) { deleting = t }
            } label: { MoreDots() }
                .accessibilityLabel("เพิ่มเติม \(t.title)")
        }
        .padding(.vertical, 12)
    }

    private func publish(_ t: ClipTemplate, _ on: Bool) async {
        do { try await API.tell("PATCH", "/v1/templates/\(t.id)", ["publish": on]); Toast.show(on ? "เผยแพร่แล้ว" : "เลิกเผยแพร่แล้ว"); await mine.load() } catch { Problem.show(error); if error.api?.code == "removed" { await mine.load() } }
    }
}
