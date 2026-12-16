import SwiftUI

/// One A4 paper: quotation, invoice or receipt. On the screen it folds to the phone's width; as a PDF it lies as on paper.
struct MoneyPaper: View {
    struct Content {
        var kind: PaperKind
        var number: String
        var date: String
        /// quotation: valid until · invoice: pay by
        var until: String?
        var from: CreatorTaxInfo
        var client = "", clientTaxId = "", clientAddress = ""
        var title = "", detail = ""
        var amount = 0.0
        /// withheld tax in percent; 0 leaves the line out
        var pct = 0.0
        var wht: Double { Books.withheld(amount, pct) }
        var net: Double { amount - wht }
    }
    let d: Content
    var printed = false
    private var qr: String? { d.kind == .invoice ? Books.promptPay(d.from.promptPayId, d.net) : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            head
            Rectangle().fill(.ink).frame(height: 2)
            side {
                person(d.kind == .receipt ? "ผู้รับเงิน" : "ผู้รับจ้าง", d.from.fullName, d.from.address, d.from.taxId)
                person(d.kind == .receipt ? "ได้รับเงินจาก" : "ลูกค้า", d.client, d.clientAddress, d.clientTaxId)
            }
            items
            if d.kind == .invoice, qr != nil || !d.from.bankAccount.isEmpty { pay }
            signatures.padding(.top, printed ? 56 : 32)
            Text("เอกสารนี้ไม่ใช่ใบกำกับภาษี").font(.app(.tiny)).foregroundStyle(.ink2).padding(.top, 12)
        }
        .font(.app(.small)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
    }

    /// two columns on paper, one above the other on a phone
    @ViewBuilder private func side(@ViewBuilder _ parts: () -> some View) -> some View {
        if printed { HStack(alignment: .top, spacing: 32) { parts() } } else { VStack(alignment: .leading, spacing: 14) { parts() } }
    }

    private var head: some View {
        side {
            VStack(alignment: .leading, spacing: 0) { Text(d.kind.name).font(.app(.title, .semibold)); Text(d.kind.english).foregroundStyle(.ink2) }.frame(maxWidth: .infinity, alignment: .leading)
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 2) {
                fact("เลขที่", d.number, bold: true)
                fact("วันที่", Books.longDate(d.date))
                if let u = d.until { fact(d.kind == .quotation ? "ยืนราคาถึง" : "กำหนดชำระ", Books.longDate(u)) }
            }
        }
    }
    private func fact(_ name: String, _ value: String, bold: Bool = false) -> some View {
        GridRow { Text(name).foregroundStyle(.ink2); Text(value).font(.app(.small, bold ? .semibold : .regular)).monospacedDigit() }
    }

    private func person(_ role: String, _ name: String, _ address: String, _ taxId: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(role).foregroundStyle(.ink2)
            Text(name).font(.app(.small, .semibold))
            if !address.isEmpty { Text(address) }
            if !taxId.isEmpty { Text("เลขประจำตัวผู้เสียภาษี \(taxId)").monospacedDigit() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var line: some View { Rectangle().fill(.n400).frame(height: 1) }
    private func amount(_ name: String, _ n: String, strong: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) { Text(name); Spacer(minLength: 0); Text(n).monospacedDigit() }.font(.app(strong ? .body : .small, strong ? .semibold : .regular))
    }

    private var items: some View {
        VStack(spacing: 10) {
            VStack(spacing: 8) { line; HStack(spacing: 16) { Text("รายการ"); Spacer(minLength: 0); Text("จำนวนเงิน (บาท)") }.font(.app(.small, .semibold)); line }
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 2) { Text(d.title).font(.app(.small, .medium)); if !d.detail.isEmpty { Text(d.detail).foregroundStyle(.ink2) } }.frame(maxWidth: .infinity, alignment: .leading)
                Text(Books.money(d.amount)).monospacedDigit()
            }
            Hairline()
            VStack(spacing: 5) {
                if d.pct > 0 { amount("ค่าจ้าง", Books.money(d.amount)); amount("หักภาษี ณ ที่จ่าย \(pct(d.pct))", "-" + Books.money(d.wht)) }
                line
                amount(d.kind == .receipt ? "รับเงินสุทธิ" : "ยอดที่ต้องชำระ", Books.money(d.net), strong: true)
                Text("(\(Books.inWords(d.net)))").foregroundStyle(.ink2).multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(maxWidth: printed ? 320 : .infinity).frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private var pay: some View {
        VStack(alignment: .leading, spacing: 14) {
            Hairline()
            HStack(spacing: 18) {
                if let qr { QRPicture(qr).frame(width: 116, height: 116).padding(6).border(.n200) }
                VStack(alignment: .leading, spacing: 1) {
                    Text("ช่องทางชำระเงิน").font(.app(.small, .semibold))
                    if qr != nil { Text("สแกน QR พร้อมเพย์ \(d.from.promptPayId) ยอด \(Books.money(d.net)) บาท") }
                    if !d.from.bankAccount.isEmpty { Text(d.from.account) }
                    Text("ชื่อบัญชี \(d.from.fullName)")
                }
                .monospacedDigit()
            }
        }
    }

    private var signatures: some View {
        let who = switch d.kind { case .quotation: ["ผู้เสนอราคา", "ผู้อนุมัติ"]; case .invoice: ["ผู้วางบิล", "ผู้รับเอกสาร"]; case .receipt: ["ผู้จ่ายเงิน", "ผู้รับเงิน"] }
        return HStack(spacing: 28) {
            ForEach(who, id: \.self) { w in
                VStack(spacing: 4) {
                    Rectangle().fill(.n400).frame(height: 1)
                    Text(w)
                    Text("วันที่ ____ / ____ / ______").foregroundStyle(.ink2).lineLimit(1).minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

extension MoneyPaper.Content {
    /// the paper as an A4 file; a very long address makes the page longer rather than cut a line
    @MainActor func file() throws -> URL {
        let a4 = CGSize(width: 595, height: 842)
        let page = MoneyPaper(d: self, printed: true).padding(.horizontal, 43).padding(.vertical, 45)
            .frame(width: a4.width, alignment: .topLeading).frame(minHeight: a4.height, alignment: .topLeading)
            .background(.white).environment(\.dynamicTypeSize, .large)
        let r = ImageRenderer(content: page)
        r.proposedSize = ProposedViewSize(width: a4.width, height: nil)
        let name = "\(kind.name) \(number)".map { "/\\:".contains($0) ? "-" : $0 }
        let to = URL.temporaryDirectory.appending(path: String(name) + ".pdf")
        var made = false
        r.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let pdf = CGContext(to as CFURL, mediaBox: &box, [kCGPDFContextTitle: String(name)] as CFDictionary) else { return }
            pdf.beginPDFPage(nil); draw(pdf); pdf.endPDFPage(); pdf.closePDF()
            made = true
        }
        guard made else { throw APIError(status: 0, message: "ทำไฟล์ PDF ไม่สำเร็จ ลองใหม่อีกครั้ง") }
        return to
    }
}
