import SwiftUI

/// Quotation, invoice and receipt for one job. What is typed here (client, number, tax) is saved on the job,
/// so the next paper starts from it.
struct PaperSheet: View {
    let item: PlannerItem
    let tax: CreatorTaxInfo
    let saved: () async -> Void
    /// the receipt waits for the day the money came in; the papers wait for the issuer's name
    let notPaidYet: () -> Void, noIssuer: () -> Void

    @State private var kind: PaperKind
    @State private var number: String
    @State private var client: String
    @State private var taxId: String
    @State private var address: String
    @State private var detail = ""
    @State private var days = 15
    @State private var withhold: Bool
    @State private var sharing: ShareThing?

    init(item: PlannerItem, tax: CreatorTaxInfo, saved: @escaping () async -> Void, notPaidYet: @escaping () -> Void, noIssuer: @escaping () -> Void) {
        self.item = item; self.tax = tax; self.saved = saved; self.notPaidYet = notPaidYet; self.noIssuer = noIssuer
        _kind = State(initialValue: item.pay == .paid ? .receipt : item.status == .posted ? .invoice : .quotation)
        _number = State(initialValue: item.paperNumber)
        _client = State(initialValue: item.brand)
        _taxId = State(initialValue: item.clientTaxId ?? "")
        _address = State(initialValue: item.clientAddress ?? "")
        _withhold = State(initialValue: (item.whtPct ?? 0) > 0)
    }

    private func tidy(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var usual: Double { (item.whtPct ?? 0) > 0 ? item.whtPct! : 3 }
    private var blocked: Bool { kind == .receipt && item.pay != .paid }
    private var paper: MoneyPaper.Content {
        let today = Books.day(.now)
        return .init(kind: kind, number: kind.prefix + tidy(number), date: kind == .receipt ? item.moneyDay : today, until: kind == .receipt ? nil : Day.add(today, days), from: tax,
                     client: tidy(client).isEmpty ? "ลูกค้า" : tidy(client), clientTaxId: tidy(taxId), clientAddress: tidy(address), title: item.title, detail: tidy(detail), amount: item.amount, pct: withhold ? usual : 0)
    }

    var body: some View {
        Screen("ออกเอกสาร", sub: item.title, closes: true) {
            Segmented([(.quotation, "เสนอราคา"), (.invoice, "แจ้งหนี้"), (.receipt, "ใบเสร็จ")], value: $kind)
            if tax.fullName.isEmpty {
                Card(spacing: 10) { Note("ใส่ชื่อของคุณก่อน เอกสารจึงมีชื่อผู้ออก", .warn); Button("ใส่ข้อมูลผู้ออกเอกสาร", action: noIssuer).buttonStyle(.line) }
            }
            if blocked {
                Card {
                    EmptyNote(.receipt, "ใบเสร็จออกได้เมื่อได้รับเงินแล้ว", "งานนี้ยังไม่ได้รับเงิน บันทึกวันที่ได้รับเงินก่อน ใบเสร็จจะใช้วันนั้น", button: "บันทึกว่าได้รับเงินแล้ว", action: notPaidYet)
                }
            } else {
                form
                MoneyPaper(d: paper).padding(20).background(.white, in: .rect(cornerRadius: 6)).shadow(color: .black.opacity(0.08), radius: 8, y: 3).accessibilityElement(children: .contain).accessibilityLabel("ตัวอย่าง\(kind.name)")
                if kind == .invoice, !tax.canBePaid {
                    VStack(alignment: .leading, spacing: 8) { Text("ยังไม่มีช่องทางรับเงินในใบนี้").font(.app(.small)).foregroundStyle(.ink2); TextLink("ใส่พร้อมเพย์หรือเลขบัญชี", action: noIssuer) }.padding(.horizontal, 4)
                }
                if kind == .receipt { Text("วันที่ในใบเสร็จคือวันที่ได้รับเงิน \(Books.longDate(item.moneyDay))").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4) }
            }
        } bottom: {
            ActionButton("ส่งหรือพิมพ์ PDF", busy: "กำลังเตรียม") { try await make() }.disabled(blocked || tax.fullName.isEmpty || tidy(number).isEmpty)
        }
        .shares($sharing)
    }

    private var form: some View {
        FormCard("รายละเอียดในเอกสาร") {
            TextInput("ชื่อลูกค้า", text: $client, help: "ชื่อบริษัทหรือร้านที่ให้ออกเอกสาร", limit: 60)
            TextInput("เลขประจำตัวผู้เสียภาษีของลูกค้า (ไม่บังคับ)", text: $taxId.digits, limit: 20).keyboardType(.numbersAndPunctuation)
            TextInput("ที่อยู่ลูกค้า (ไม่บังคับ)", text: $address, lines: 2...5, limit: 300)
            TextInput("รายละเอียดใต้ชื่องาน (ไม่บังคับ)", text: $detail, help: "เช่น คลิป 1 ชิ้น ลง TikTok ใช้ยิงแอดได้ 30 วัน", lines: 2...6, limit: 400)
            TextInput("เลขที่เอกสาร", text: $number, error: tidy(number).isEmpty ? "ใส่เลขที่เอกสาร" : nil, limit: 40).autocorrectionDisabled()
            if kind != .receipt { MenuInput(kind == .quotation ? "ยืนราคา" : "ให้เวลาชำระ", [7, 15, 30, 45, 60].map { ($0, "\($0) วัน") }, value: $days) }
            SwitchRow("ลูกค้าหักภาษี ณ ที่จ่าย \(pct(usual))", sub: "ลูกค้าที่เป็นบริษัทมักหักไว้แล้วออกใบ 50 ทวิให้คุณ ถ้าไม่แน่ใจ ถามลูกค้าก่อน", on: $withhold)
        }
    }

    /// the server keeps it first: a paper that went out always has its number and tax on the job
    private func make() async throws {
        let p = paper
        try await API.tell("PATCH", "/v1/hub/planner/items/\(item.id)", JSONValue.object(["invoiceNo": .string(tidy(number)), "brand": .string(tidy(client)), "clientTaxId": .string(p.clientTaxId), "clientAddress": .string(p.clientAddress), "whtPct": p.pct > 0 ? .number(p.pct) : .null]))
        sharing = ShareThing(try p.file())
        await saved()
    }
}

extension Binding where Value == String {
    /// digits, spaces and dashes only: ids and account numbers
    var digits: Binding<String> { Binding { wrappedValue } set: { wrappedValue = $0.filter { $0.isASCII && $0.isNumber || $0 == " " || $0 == "-" } } }
}
