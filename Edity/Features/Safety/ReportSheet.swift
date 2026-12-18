import SwiftUI

/// Telling Edity about something: one reason, a few words if there are any, and a block along with it.
struct ReportSheet: View {
    let what: Reportable
    var person: OtherPerson?
    @Binding var end: SafetyEnd
    @State private var reason: ReportReason?
    @State private var note = ""
    @State private var block = false
    @State private var busy = false
    @State private var sent: ReportAnswer?
    @State private var bad: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack { if let sent { thanks(sent) } else { form } }
            .inSheet()
            .interactiveDismissDisabled(busy || (sent == nil && !note.isEmpty))
            .presentationDragIndicator(.visible).presentationCornerRadius(32)
    }

    private var form: some View {
        Screen(what.title, closes: true) {
            Text(what.name).font(.app(.body)).foregroundStyle(.n700).lineLimit(2).padding(.horizontal, 4)
            Group {
            Card(spacing: 4) {
                CardHead("เกิดอะไรขึ้น")
                VStack(spacing: 0) {
                    ForEach(Labels.reportReasons.items) { r in
                        if r.id != Labels.reportReasons.items.first?.id { Hairline() }
                        line(ReportReason(rawValue: r.id), r.label)
                    }
                }
            }
            if let person { Card { SwitchRow("บล็อก \(person.name) ด้วย", sub: Safety.blockMeans, on: $block) } }
            Card { TextInput("เล่าเพิ่มให้ทีมงานฟัง (ไม่บังคับ)", text: $note, prompt: "เกิดเมื่อไร เขาพูดหรือทำอะไร", lines: 3...8, limit: Safety.noteMax) }
            }
            .disabled(busy)
            if let bad { Note(bad, .bad) }
        } bottom: {
            ActionButton("ส่งรายงาน", busy: "กำลังส่ง") { await send() }.disabled(reason == nil)
        }
    }

    private func line(_ r: ReportReason, _ label: String) -> some View {
        Button { Haptic.pick(); reason = r } label: {
            HStack(spacing: 12) {
                Image(systemName: reason == r ? "largecircle.fill.circle" : "circle").font(.system(size: 22)).foregroundStyle(reason == r ? .ink : .muted)
                Text(label).font(.app(.body)).foregroundStyle(.ink).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8).frame(minHeight: 48).contentShape(.rect)
        }
        .buttonStyle(RowPress()).accessibilityAddTraits(reason == r ? .isSelected : [])
    }

    private func send() async {
        guard let reason else { return }
        busy = true
        bad = nil
        defer { busy = false }
        do {
            let a = try await Safety.report(what.request(reason, note: note, block: block))
            end.blocked = a.blocked
            Haptic.done()
            withAnimation(.move) { sent = a }
        } catch {
            if let t = error.thai { bad = "ส่งรายงานไม่สำเร็จ \(t)"; Haptic.failed() }
        }
    }

    private func thanks(_ a: ReportAnswer) -> some View {
        Screen("ได้รับรายงานแล้ว", closes: true) {
            Card { EmptyNote(.shield, "ขอบคุณที่บอก", Safety.received) }
            if a.blocked, let person {
                Card(padding: 0) {
                    Row(.user, "คุณบล็อก \(person.name) แล้วด้วย", sub: "เลิกบล็อกได้ทุกเมื่อในตั้งค่าบัญชี", action: { end.list = true; dismiss() })
                        .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
                }
            }
        } bottom: { Button("เสร็จแล้ว") { dismiss() }.buttonStyle(.inkLarge) }
    }
}
