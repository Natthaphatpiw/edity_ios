import SwiftUI

/// What a block does, before it is done; afterwards, where to undo it.
struct BlockSheet: View {
    let person: OtherPerson
    @Binding var end: SafetyEnd
    @State private var bad: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if end.blocked {
            Panel("บล็อก \(person.name) แล้ว", "เราไม่แจ้งให้อีกฝ่ายรู้ เลิกบล็อกได้ทุกเมื่อในตั้งค่าบัญชี") {
                Button("เสร็จแล้ว") { dismiss() }.buttonStyle(.inkLarge)
                Button("ดูคนที่บล็อกไว้") { end.list = true; dismiss() }.buttonStyle(.lineLarge)
            }
        } else {
            Panel("บล็อก \(person.name)") {
                Points(Safety.blockDetails)
                if let bad { Note(bad, .bad) }
                ActionButton("บล็อก", busy: "กำลังบล็อก", style: .deleteLarge) {
                    bad = nil
                    do { try await Safety.block(person); Haptic.done(); withAnimation(.move) { end.blocked = true } }
                    catch { if let t = error.thai { bad = "บล็อกไม่สำเร็จ \(t)"; Haptic.failed() } }
                }
                Button("ยังก่อน") { dismiss() }.buttonStyle(.lineLarge)
            }
        }
    }
}
