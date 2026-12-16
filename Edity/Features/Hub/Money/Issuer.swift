import SwiftUI

/// Who issues the papers and where clients (and Edity) send the money, as it stands.
struct IssuerCard: View {
    let tax: CreatorTaxInfo
    let edit: () -> Void
    private var lines: [(String, String)] { [("ชื่อ", tax.fullName), ("เลขผู้เสียภาษี", tax.taxId), ("ที่อยู่", tax.address), ("พร้อมเพย์", tax.promptPayId), ("บัญชี", tax.account)].filter { !$0.1.isEmpty } }

    var body: some View {
        Card {
            CardHead("ข้อมูลผู้ออกเอกสารและรับเงิน", sub: "ขึ้นบนเอกสารทุกใบ และเป็นบัญชีที่ Edity ใช้โอนเงินให้คุณ ไม่แสดงในโปรไฟล์")
            if lines.isEmpty { Button("ใส่ข้อมูล", action: edit).buttonStyle(.line) } else {
                VStack(spacing: 0) { ForEach(lines, id: \.0) { Pair($0.0, $0.1) } }
                Button("แก้ไข", action: edit).buttonStyle(.line)
            }
        }
    }
}

struct IssuerSheet: View {
    let first: CreatorTaxInfo
    let saved: (CreatorTaxInfo) -> Void
    @State private var f: CreatorTaxInfo
    @Environment(\.dismiss) private var dismiss
    init(_ first: CreatorTaxInfo, saved: @escaping (CreatorTaxInfo) -> Void) { self.first = first; self.saved = saved; _f = State(initialValue: first) }

    private var badTax: Bool { !f.taxId.isEmpty && f.taxId.filter(\.isNumber).count != 13 }
    private var badPay: Bool { let d = f.promptPayId.filter(\.isNumber); return !f.promptPayId.isEmpty && !(d.count == 10 && d.hasPrefix("0") || d.count == 13 || d.count == 15) }
    private struct Answer: Decodable { let taxInfo: CreatorTaxInfo }

    var body: some View {
        Screen("ผู้ออกเอกสารและรับเงิน", closes: true) {
            FormCard("ผู้ออกเอกสาร") {
                TextInput("ชื่อ นามสกุล หรือชื่อบริษัท", text: $f.fullName, help: "ตรงกับบัตรประชาชนหรือทะเบียนบริษัท", limit: 120).textContentType(.name)
                TextInput("เลขประจำตัวผู้เสียภาษี (ไม่บังคับ)", text: $f.taxId.digits, help: "บุคคลธรรมดาใช้เลขบัตรประชาชน 13 หลัก", error: badTax ? "ต้องมี 13 หลัก" : nil, limit: 20).keyboardType(.numbersAndPunctuation)
                TextInput("ที่อยู่ (ไม่บังคับ)", text: $f.address, lines: 2...5, limit: 300).textContentType(.fullStreetAddress)
            }
            FormCard("บัญชีรับเงิน") {
                TextInput("พร้อมเพย์ (ไม่บังคับ)", text: $f.promptPayId.digits, help: "ใช้ทำ QR ในใบแจ้งหนี้", error: badPay ? "ใส่เบอร์มือถือ 10 หลัก หรือเลข 13 หลัก" : nil, limit: 20).keyboardType(.numbersAndPunctuation)
                TextInput("ธนาคาร (ไม่บังคับ)", text: $f.bankName, help: "เช่น กสิกรไทย", limit: 60)
                TextInput("เลขที่บัญชี (ไม่บังคับ)", text: $f.bankAccount.digits, help: "ชื่อบัญชีต้องตรงกับชื่อด้านบน", limit: 40).keyboardType(.numbersAndPunctuation)
            }
        } bottom: {
            ActionButton("บันทึก", busy: "กำลังบันทึก") {
                let a: Answer = try await API.send("PUT", "/v1/hub/finance/tax-info", f)
                Haptic.done()
                saved(a.taxInfo)
                dismiss()
            }
            .disabled(badTax || badPay || f == first)
        }
        .interactiveDismissDisabled(f != first)
    }
}
