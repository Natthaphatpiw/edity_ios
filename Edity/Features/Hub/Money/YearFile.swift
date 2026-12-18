import Foundation

/// The year as a spreadsheet: a summary per payer, then every line. Opens in Excel with Thai intact.
enum YearFile {
    private struct Line { let day, payer, taxId, what: String; let gross, pct, wht: Double; let doc: String }
    private struct Payer { var taxId = "", count = 0, gross = 0.0, wht = 0.0, missing = 0 }
    private enum Cell { case text(String), number(Double) }

    /// `f.payouts` must be all of them, not the first page
    static func make(_ f: FinanceSummary) throws -> URL {
        let file = URL.temporaryDirectory.appending(path: "edity-รายได้-\(Books.be(Int(f.year))).csv")
        try Data(("\u{feff}" + text(f)).utf8).write(to: file)
        return file
    }

    /// names come from outside (a brand can write to the creator), so a cell may never start a formula
    private static func written(_ c: Cell) -> String {
        switch c {
        case .number(let n): return "\"\(n == n.rounded() ? String(Int(n)) : String(n))\""
        case .text(let v):
            // a 13-digit id would turn into 1.1E+12: written as text, the way Excel and Sheets both read
            if v.count == 13, v.allSatisfy({ $0.isASCII && $0.isNumber }) { return "\"=\"\"\(v)\"\"\"" }
            let s = v.first.map { "=+-@\t\r".contains($0) } == true ? "'" + v : v
            return "\"\(s.replacing("\"", with: "\"\""))\""
        }
    }

    private static func text(_ f: FinanceSummary) -> String {
        let year = Int(f.year), thai = Locale(identifier: "th_TH")
        let own = f.items.filter { $0.pay == .paid }.map { Line(day: $0.moneyDay, payer: $0.brand.isEmpty ? "ไม่ระบุผู้จ่าย" : $0.brand, taxId: $0.clientTaxId ?? "", what: $0.title, gross: $0.amount, pct: $0.whtPct ?? 0, wht: $0.withheld, doc: $0.taxDoc != nil ? "มีแล้ว" : ($0.whtPct ?? 0) > 0 ? "ยังไม่มี" : "") }
        let edity = f.payouts.filter { $0.year == year }.map { Line(day: Books.day($0.paidAt), payer: "Edity", taxId: "", what: $0.label, gross: $0.netThb, pct: $0.whtThb > 0 && $0.netThb > 0 ? ($0.whtThb / $0.netThb * 100).rounded() : 0, wht: $0.whtThb, doc: $0.whtThb > 0 ? "ขอจาก Edity" : "") }
        let lines = (own + edity).sorted { let c = $0.payer.compare($1.payer, locale: thai); return c == .orderedSame ? $0.day < $1.day : c == .orderedAscending }

        var order: [String] = [], payers: [String: Payer] = [:]
        for l in lines {
            if payers[l.payer] == nil { order.append(l.payer) }
            var p = payers[l.payer] ?? Payer()
            if p.taxId.isEmpty { p.taxId = l.taxId }
            p.count += 1; p.gross += l.gross; p.wht += l.wht
            if l.wht > 0, l.doc != "มีแล้ว" { p.missing += 1 }
            payers[l.payer] = p
        }
        func id(_ v: String) -> Cell { .text(!v.isEmpty && v.allSatisfy { $0.isNumber || $0 == " " || $0 == "-" } ? v.filter(\.isNumber) : v) }
        let gross = lines.reduce(0) { $0 + $1.gross }, wht = lines.reduce(0) { $0 + $1.wht }
        func names(_ t: String...) -> [Cell] { t.map { .text($0) } }

        var rows: [[Cell]] = [
            names("สรุปรายได้ปีภาษี \(Books.be(year)) จาก Edity"),
            names("เป็นสรุปจากรายการที่คุณบันทึก นับตามวันที่ได้รับเงิน ใช้ประกอบการยื่น ภ.ง.ด.90 ตรวจประเภทเงินได้และค่าใช้จ่ายกับนักบัญชีก่อนยื่น"),
            [], names("สรุปตามผู้จ่าย"),
            names("ผู้จ่าย", "เลขประจำตัวผู้เสียภาษี", "จำนวนงาน", "รายได้ก่อนหักภาษี", "ภาษีถูกหัก ณ ที่จ่าย", "รับสุทธิ", "ใบ 50 ทวิ ที่ยังขาด"),
        ]
        rows += order.map { n in let p = payers[n]!; return [.text(n), id(p.taxId), .number(Double(p.count)), .number(p.gross), .number(p.wht), .number(p.gross - p.wht), .number(Double(p.missing))] }
        rows += [
            [.text("รวม"), .text(""), .number(Double(lines.count)), .number(gross), .number(wht), .number(gross - wht), .text("")],
            [], names("รายการทั้งหมด"),
            names("วันที่ได้รับเงิน", "ผู้จ่าย", "เลขประจำตัวผู้เสียภาษี", "งาน", "รายได้ก่อนหักภาษี", "หัก ณ ที่จ่าย (%)", "ภาษีถูกหัก", "รับสุทธิ", "ใบ 50 ทวิ"),
        ]
        rows += lines.map { [.text($0.day), .text($0.payer), id($0.taxId), .text($0.what), .number($0.gross), .number($0.pct), .number($0.wht), .number($0.gross - $0.wht), .text($0.doc)] }
        return rows.map { $0.map(written).joined(separator: ",") }.joined(separator: "\r\n")
    }
}
