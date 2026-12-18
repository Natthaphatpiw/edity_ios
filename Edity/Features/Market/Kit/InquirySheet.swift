import SwiftUI

/// A brand asks for a quote. It lands in the creator's planner as a new deal.
struct InquirySheet: View {
    let path: String
    let name: String
    @State private var brand = ""
    @State private var contact = ""
    @State private var budget = 0.0
    @State private var message = ""
    @State private var tried = false
    @State private var sent = false
    @Environment(\.dismiss) private var dismiss

    private func tidy(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var noBrand: Bool { tidy(brand).count < 2 }
    /// a LINE ID can be nearly anything; what looks like an address or a number has to be a whole one
    private var badContact: String? { tidy(contact).count < 4 ? "ใส่ช่องทางติดต่อกลับ" : contact.contains("@") && !tidy(contact).hasPrefix("@") ? Check.emailProblem(contact) : tidy(contact).allSatisfy { $0.isNumber || "+- ".contains($0) } ? Check.phoneProblem(contact) : nil }

    var body: some View {
        if sent {
            Panel("ส่งให้ครีเอเตอร์แล้ว", "\(name) จะติดต่อกลับทาง \(tidy(contact))") { Button("ปิด") { dismiss() }.buttonStyle(.inkLarge) }
        } else {
            Panel("ขอใบเสนอราคาจาก \(name)", "บอกสั้น ๆ ว่าอยากได้อะไร ครีเอเตอร์จะติดต่อกลับเอง") {
                TextInput("ชื่อแบรนด์หรือร้าน", text: $brand, error: tried && noBrand ? "ใส่ชื่อแบรนด์หรือร้าน" : nil, limit: 80) { noBrand ? "ใส่ชื่อแบรนด์หรือร้าน" : nil }.textContentType(.organizationName)
                TextInput("ติดต่อกลับทางไหน", text: $contact, help: "LINE ID เบอร์โทร หรืออีเมล", error: tried ? badContact : nil, limit: 120) { badContact }.textInputAutocapitalization(.never).autocorrectionDisabled()
                NumberInput("งบประมาณ (ไม่บังคับ)", value: $budget, unit: "บาท")
                TextInput("อยากได้คลิปแบบไหน (ไม่บังคับ)", text: $message, help: "สินค้าอะไร กี่คลิป อยากลงเมื่อไร", lines: 4...9, limit: 1000)
                ActionButton("ส่งคำขอ", busy: "กำลังส่ง") {
                    tried = true
                    guard !noBrand, badContact == nil else { return Haptic.failed() }
                    try await API.tell("POST", "\(path)/inquire", JSONValue.object(["brandName": .string(tidy(brand)), "contact": .string(tidy(contact)), "budget": .number(budget), "message": .string(tidy(message)), "website": ""]))
                    Haptic.done()
                    withAnimation(.move) { sent = true }
                }
            }
        }
    }
}
