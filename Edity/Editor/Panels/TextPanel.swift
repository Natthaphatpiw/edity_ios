import SwiftUI

struct TextPanel: View {
    let model: EditorModel
    private static let groups: [(String, [String])] = [("เฮดไลน์ / ฮุก", ["title"]), ("ป้ายราคา ชวนกด ป้ายเล็ก", ["price", "cta", "label"])]

    var body: some View {
        ToolPanel("ข้อความ", model) {
            PanelHint("กดเพื่อเพิ่มที่หัวอ่าน แล้วแก้ข้อความในแผงปรับแต่ง")
            ForEach(Self.groups, id: \.0) { title, roles in
                VStack(alignment: .leading, spacing: 8) {
                    Text(title).font(.app(.small, .semibold)).foregroundStyle(.ink)
                    TextLooks(model: model, looks: EditorCatalog.texts.filter { roles.contains($0.role) }) { model.addText($0.id) }
                }
            }
        }
    }
}

struct CaptionPanel: View {
    let model: EditorModel
    let chat: () -> Void

    var body: some View {
        let n = model.project.clips.filter(\.isCaption).count
        ToolPanel("ซับ", model) {
            PanelHint("ซับไทยตัดบรรทัดตามคำ ไม่ตัดกลางคำ เน้นคำสำคัญเป็นสีได้")
            Button(action: chat) { Text("ให้น้อง Edity ถอดเสียงทำซับ").frame(maxWidth: .infinity) }.buttonStyle(.skyPill)
            PanelHint("พิมพ์บอกน้อง Edity ได้เลย เช่น “ทำซับให้หน่อย ขาวขอบดำ เน้นคำว่า ติดทน”")
            Button { model.addText("caption-kol-clean") } label: { Label("เพิ่มซับเอง 1 บรรทัด", systemImage: "plus").frame(maxWidth: .infinity) }.buttonStyle(.line)
            Text(n > 0 ? "สไตล์ซับ (ใช้กับซับทั้งหมด \(n) บรรทัด)" : "สไตล์ซับ").font(.app(.small, .semibold)).foregroundStyle(.ink).padding(.top, 6)
            TextLooks(model: model, looks: EditorCatalog.texts.filter { $0.role == "caption" }, lit: true) { l in n > 0 ? model.captionLook(l) : model.addText(l.id) }
        }
    }
}
