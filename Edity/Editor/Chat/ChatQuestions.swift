import SwiftUI

/// What Edity asks before it cuts, inside the conversation. Every question starts on the recommended answer, so a press on the button is enough.
struct ChatQuestions: View {
    @Bindable var q: CutQuestions
    let answer: (CutQuestions.Reply) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if !q.summary.isEmpty { Text(q.summary).font(.app(.small)).foregroundStyle(.ink2) }
            let shown = q.shown
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, one in
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(i + 1). \(withoutPictographs(one.question))").font(.app(.body, .semibold)).foregroundStyle(.ink).fixedSize(horizontal: false, vertical: true)
                    if !one.hint.isEmpty { PanelHint(withoutPictographs(one.hint)) }
                    if one.inputType == .multi { Text("เลือกได้หลายข้อ").font(.app(.small, .medium)).foregroundStyle(.skyDeep) }
                    QuestionControl(q: q, one: one)
                }
            }
            if !q.products.isEmpty { names }
            if !shown.isEmpty { TextInput("หมายเหตุเพิ่มเติม ไม่บังคับ", text: $q.note, prompt: "เช่น เน้นคำว่าราคาหลักร้อยให้ชัด หรือไม่ต้องใส่เพลงเลย", lines: 1...4) }
            VStack(spacing: 8) {
                Button { answer(q.reply) } label: { Text("ยืนยันและเริ่มตัดต่อ").frame(maxWidth: .infinity) }.buttonStyle(.ink)
                Button { answer(q.skipped) } label: { Text("ข้าม ใช้ค่าแนะนำ").frame(maxWidth: .infinity) }.buttonStyle(.line)
            }
        }
        .padding(14).overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.n200, lineWidth: 1) }
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ชื่อสินค้าที่ AI อ่านได้").font(.app(.body, .semibold)).foregroundStyle(.ink)
            PanelHint("แก้ชื่อแบรนด์ ชื่อรุ่น หรือเบอร์สีให้ตรงกับของจริง ชื่อที่นี่คือชื่อที่จะขึ้นบนคลิป")
            ForEach($q.products, id: \.key) { $p in
                VStack(alignment: .leading, spacing: 8) {
                    TextInput("แบรนด์", text: $p.brand, limit: 60)
                    TextInput("ชื่อรุ่น เบอร์สี", text: $p.name, limit: 100)
                    let b = TypedAccents.fix(p.brand), n = TypedAccents.fix(p.name)
                    if !(b.pairs + n.pairs).isEmpty { Button("เปลี่ยน \(TypedAccents.label(b.pairs + n.pairs))") { p.brand = b.result; p.name = n.result }.buttonStyle(.lineSmall) }
                }
            }
        }
    }
}
