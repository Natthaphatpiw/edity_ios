import SwiftUI

/// The work broken into small steps, ticked one by one.
struct PlannerSteps: View {
    let draft: PlannerDraft
    @State private var step = ""
    @FocusState private var typing: Bool

    private var list: [PlannerCheck] { draft.f.checklist }

    var body: some View {
        Card {
            CardHead("เช็กลิสต์", sub: list.isEmpty ? "แตกงานเป็นขั้นเล็กๆ แล้วติ๊กทีละขั้น" : "ทำแล้ว \(list.filter(\.done).count) จาก \(list.count) ขั้น")
            if !list.isEmpty { VStack(spacing: 0) { ForEach(list) { line($0) } }.padding(.leading, -10).padding(.trailing, -12) }
            if list.count < 30 {
                HStack(spacing: 8) {
                    TextField("", text: $step, prompt: Text("เพิ่มขั้นตอน").foregroundStyle(.muted)).focused($typing).submitLabel(.next).onSubmit { add(); typing = true }.fieldBox().accessibilityLabel("เพิ่มขั้นตอน")
                    Button("เพิ่ม", action: add).buttonStyle(.line).disabled(step.trimmedText.isEmpty)
                }
            } else { Text("ครบ 30 ขั้นแล้ว").font(.app(.small)).foregroundStyle(.ink2) }
        }
    }

    private func line(_ c: PlannerCheck) -> some View {
        HStack(spacing: 2) {
            Button { Haptic.tap(); change(c.id) { $0.done.toggle() } } label: {
                Image(systemName: c.done ? "checkmark.circle.fill" : "circle").font(.system(size: 23)).foregroundStyle(c.done ? .ink : .n400).frame(width: 44, height: 44).contentShape(.rect)
            }
            .accessibilityLabel(c.text).accessibilityValue(c.done ? "ทำแล้ว" : "ยังไม่ทำ")
            TextField("ขั้นตอน", text: Binding { list.first { $0.id == c.id }?.text ?? "" } set: { t in change(c.id, now: false) { $0.text = String(t.prefix(160)) } })
                .font(.app(.body)).foregroundStyle(c.done ? .ink2 : .ink).strikethrough(c.done).tint(.skyDeep).submitLabel(.done).frame(minHeight: 44)
            Button { draft.set(\.checklist, .checklist, list.filter { $0.id != c.id }, now: true) } label: { Image(systemName: "xmark").font(.system(size: 13, weight: .semibold)).foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }
                .accessibilityLabel("ลบขั้น \(c.text)")
        }
        .buttonStyle(Press())
    }

    private func change(_ id: String, now: Bool = true, _ edit: (inout PlannerCheck) -> Void) {
        var l = list
        guard let i = l.firstIndex(where: { $0.id == id }) else { return }
        edit(&l[i])
        draft.set(\.checklist, .checklist, l, now: now)
    }

    private func add() {
        let t = String(step.trimmedText.prefix(160))
        guard !t.isEmpty, list.count < 30 else { return }
        draft.set(\.checklist, .checklist, list + [PlannerCheck(id: "c_" + String(UUID().uuidString.prefix(8)).lowercased(), text: t, done: false)], now: true)
        step = ""
    }
}
