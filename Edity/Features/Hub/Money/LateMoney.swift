import SwiftUI

/// Work that is up but not paid, 15 and 30 days on, with a message ready to send.
struct LateMoney: View {
    let items: [PlannerItem]
    let ask: (PlannerItem) -> Void, paid: (PlannerItem) -> Void

    var body: some View {
        Card {
            CardHead("ลงคลิปแล้วเกิน 15 วัน ยังไม่ได้เงิน", sub: "\(items.count) งาน รวม \(Fmt.baht(items.reduce(0) { $0 + $1.amount })) นับทุกปี")
            Rows(items) { it in
                VStack(alignment: .leading, spacing: 10) {
                    Beside(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(it.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                            Flow(spacing: 8) { if !it.brand.isEmpty { Text(it.brand).font(.app(.small)).foregroundStyle(.ink2) }; Tag("\(it.daysUnpaid) วันแล้ว", .bad) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Fmt.baht(it.amount)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
                    }
                    Flow(spacing: 8) {
                        Button("ข้อความตามเงิน") { ask(it) }.buttonStyle(.inkSmall)
                        Button("ได้เงินแล้ว") { paid(it) }.buttonStyle(.lineSmall)
                    }
                }
                .padding(.vertical, 12)
            }
        }
    }
}

/// the message, with the ending the creator speaks with; theirs to change before it goes out
struct ReminderPanel: View {
    let item: PlannerItem
    let tax: CreatorTaxInfo
    @AppStorage("politeEnd") private var end = "ค่ะ"
    @State private var text = ""
    @State private var copied = false

    var body: some View {
        Panel("ข้อความตามเงิน", (item.clientContact ?? "").isEmpty ? "แก้ให้เป็นคำของคุณเองก่อนส่งได้" : "ส่งให้ลูกค้าทาง \(item.clientContact!)") {
            Segmented([("ค่ะ", "ลงท้าย ค่ะ"), ("ครับ", "ลงท้าย ครับ")], value: $end)
            TextInput("", text: $text, prompt: "ข้อความตามเงิน", lines: 5...12)
            Beside(spacing: 10) {
                Button(copied ? "คัดลอกแล้ว" : "คัดลอก") { UIPasteboard.general.string = text; Haptic.done(); copied = true }.buttonStyle(.lineLarge)
                ShareLink(item: text) { Text("ส่งข้อความ") }.buttonStyle(.inkLarge)
            }
        }
        .onAppear { write() }
        .onChange(of: end) { write() }
        .onChange(of: text) { copied = false }
    }
    private func write() { text = Books.reminder(item, polite: end, tax) }
}
