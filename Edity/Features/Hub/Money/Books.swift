import Foundation

/// Words, numbers and the spreadsheet of the finance screens, the same as the website's.
enum Books {
    /// days count in Thailand, wherever the phone is
    private static let thai: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 7 * 3600)!; return c }()

    /// "2026-12-15" of a moment
    static func day(_ iso: String?) -> String { Fmt.date(iso).map { day($0) } ?? "" }
    static func day(_ d: Date) -> String { let c = thai.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!) }
    static var thisYear: Int { year(day(.now)) }
    static func year(_ day: String) -> Int { Int(day.prefix(4)) ?? 0 }
    /// the Buddhist year
    static func be(_ year: Int) -> String { String(year + 543) }

    static func monthName(_ key: String) -> String { let m = Int(key.dropFirst(5).prefix(2)) ?? 0; return (1...12).contains(m) ? Fmt.monthsLong[m - 1] : key }
    /// "13 ธันวาคม 2569"
    static func longDate(_ day: String) -> String { let p = day.split(separator: "-").compactMap { Int($0) }; return p.count == 3 ? "\(p[2]) \(Fmt.monthsLong[p[1] - 1]) \(be(p[0]))" : day }

    private static let cents: NumberFormatter = { let f = NumberFormatter(); f.locale = Locale(identifier: "en_US"); f.numberStyle = .decimal; f.minimumFractionDigits = 2; f.maximumFractionDigits = 2; return f }()
    /// "13,164.00", for documents
    static func money(_ n: Double) -> String { cents.string(from: n as NSNumber) ?? "" }
    /// tax the client takes off, to the baht, rounded the same way as the year's totals
    static func withheld(_ amount: Double, _ pct: Double?) -> Double { (amount * (pct ?? 0) / 100).rounded(.toNearestOrAwayFromZero) }

    // MARK: an amount in Thai words, as documents carry it

    private static let digit = ["", "หนึ่ง", "สอง", "สาม", "สี่", "ห้า", "หก", "เจ็ด", "แปด", "เก้า"]
    private static let place = ["", "สิบ", "ร้อย", "พัน", "หมื่น", "แสน"]
    private static func words(_ n: Int, after: Bool = false) -> String {
        if n >= 1_000_000 { return words(n / 1_000_000) + "ล้าน" + (n % 1_000_000 > 0 ? words(n % 1_000_000, after: true) : "") }
        let s = String(n).compactMap(\.wholeNumberValue)
        var out = ""
        for (i, d) in s.enumerated() where d > 0 {
            let p = s.count - 1 - i
            if p == 1 { out += d == 1 ? "สิบ" : d == 2 ? "ยี่สิบ" : digit[d] + "สิบ" }
            else if p == 0, d == 1, after || s.count > 1 { out += "เอ็ด" }
            else { out += digit[d] + place[p] }
        }
        return out
    }
    static func inWords(_ n: Double) -> String { n > 0 ? words(Int(n.rounded())) + "บาทถ้วน" : "ศูนย์บาทถ้วน" }

    // MARK: asking for late money

    static func reminder(_ it: PlannerItem, polite end: String, _ tax: CreatorTaxInfo) -> String {
        let ask = end == "ค่ะ" ? "คะ" : "ครับ", days = it.daysUnpaid
        let pay = [tax.promptPayId.isEmpty ? "" : "พร้อมเพย์ \(tax.promptPayId)", tax.bankAccount.isEmpty ? "" : tax.account].filter { !$0.isEmpty }.joined(separator: " หรือ ")
        let net = Fmt.number(it.amount - it.withheld)
        var l = days >= 30
            ? ["สวัสดี\(end) ขออนุญาตติดตามค่าจ้างงาน \"\(it.title)\" ยอด \(net) บาท ซึ่งลงคลิปไปแล้ว \(days) วัน\(end)", "รบกวนแจ้งวันที่จะโอนให้ทราบได้ไหม\(ask) หากติดเอกสารส่วนไหน ส่งให้ใหม่ได้ทันที\(end)"]
            : ["สวัสดี\(end) ขอสอบถามเรื่องค่าจ้างงาน \"\(it.title)\" ยอด \(net) บาท ที่ลงคลิปไปเมื่อ \(days) วันก่อน\(end)", "ไม่แน่ใจว่ารอบโอนเป็นวันไหน\(ask) หากต้องการใบแจ้งหนี้หรือเอกสารเพิ่ม แจ้งได้เลย\(end)"]
        if !pay.isEmpty { l.append("ช่องทางรับเงิน: \(pay)" + (tax.fullName.isEmpty ? "" : " ชื่อ \(tax.fullName)")) }
        return (l + ["ขอบคุณมาก\(end)"]).joined(separator: "\n")
    }

    // MARK: PromptPay of the creator's own account

    /// The text inside a PromptPay QR, by the rules of EMVCo; nil when the id is not a mobile number (10 digits), a tax or national id (13) or an e-wallet (15).
    static func promptPay(_ id: String, _ amount: Double) -> String? {
        func part(_ tag: String, _ v: String) -> String { tag + String(format: "%02d", v.count) + v }
        let d = id.filter(\.isNumber)
        let to: (String, String)? = d.count == 10 && d.hasPrefix("0") ? ("01", "0066" + d.dropFirst()) : d.count == 13 ? ("02", d) : d.count == 15 ? ("03", d) : nil
        guard let to, amount > 0 else { return nil }
        let body = part("00", "01") + part("01", "12") + part("29", part("00", "A000000677010111") + part(to.0, to.1)) + part("53", "764") + part("54", String(format: "%.2f", amount)) + part("58", "TH") + "6304"
        var crc: UInt16 = 0xffff
        for b in body.utf8 { crc ^= UInt16(b) << 8; for _ in 0..<8 { crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1 } }
        return body + String(format: "%04X", crc)
    }
}

/// The three papers of a job.
enum PaperKind: String, CaseIterable, Identifiable {
    case quotation, invoice, receipt
    var id: String { rawValue }
    var name: String { switch self { case .quotation: "ใบเสนอราคา"; case .invoice: "ใบแจ้งหนี้"; case .receipt: "ใบเสร็จรับเงิน" } }
    var english: String { rawValue.capitalized }
    var prefix: String { switch self { case .quotation: "QT"; case .invoice: "IV"; case .receipt: "RC" } }
}

extension PlannerItem {
    /// the day a job's money counts on: the day it came in, or the day it is planned for
    var moneyDay: String { pay == .paid && !(paidAt ?? "").isEmpty ? Books.day(paidAt) : day ?? Books.day(createdAt) }
    var withheld: Double { Books.withheld(amount, whtPct) }
    /// days since the clip went up, for work that is still unpaid
    var daysUnpaid: Int { max(0, Int(Date.now.timeIntervalSince(Fmt.date(postedAt) ?? Fmt.date(day) ?? Fmt.date(updatedAt) ?? .now) / 86_400)) }
    /// one number per job, shared by its three papers; the creator may type their own
    var paperNumber: String { if let n = invoiceNo, !n.isEmpty { return n }; let d = Books.day(createdAt); return "\(Books.be(Books.year(d)).suffix(2))\(d.dropFirst(5).prefix(2))-\(id.filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.suffix(5).uppercased())" }
    var taxDoc: URL? { taxDocUrl.flatMap { $0.isEmpty ? nil : URL(string: $0) } }
}

extension CreatorTaxInfo {
    /// "กสิกรไทย 123-4-56789-0"
    var account: String { "\(bankName) \(bankAccount)".trimmingCharacters(in: .whitespaces) }
    var canBePaid: Bool { !promptPayId.isEmpty || !bankAccount.isEmpty }
}

extension Payout {
    /// the year the money arrived, nil while it has not
    var year: Int? { status == "paid" && !(paidAt ?? "").isEmpty ? Books.year(Books.day(paidAt)) : nil }
    var toAccount: Double { netThb - whtThb }
}
