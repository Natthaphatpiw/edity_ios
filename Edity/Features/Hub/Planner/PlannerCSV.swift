import Foundation

/// A month of the planner as a file a spreadsheet opens.
enum PlannerCSV {
    /// nil when nothing is dated in that month
    static func file(_ d: PlannerData, month: String) throws -> URL? {
        let items = d.items.filter { $0.day.map(Day.month) == month }.map { PlannerEntry($0) }.sorted(by: PlannerEntry.order).compactMap(\.item)
        var rows = items.map { i -> [Cell] in
            [.text(i.day), .text(i.time), .text(Labels.plannerKind[i.kind]), .text(i.title), .text(i.kind == .income ? nil : Labels.plannerStatus[i.status]), .text(i.brand), .text(i.platforms.map { Labels.platforms[$0] }.joined(separator: " / ")),
             .text(i.dealType.map { Labels.dealTypes[$0] }), .number(i.hasMoney ? i.amount : nil), .text(i.hasMoney ? Labels.payStatus[i.pay] : nil), .text(i.postUrl), .number(i.views), .text(i.notes)]
        }
        rows += d.orders.filter { Day.month($0.date) == month }.map { o in
            [.text(o.date), .text(nil), .text("ออเดอร์ Edity"), .text(o.title), .text(Labels.orderStatus[o.status]), .text(o.brand), .text(nil), .text(nil), .number(o.net), .text(Labels.payStatus[o.paid ? "paid" : "waiting"]), .text(nil), .number(nil), .text(nil)]
        }
        guard !rows.isEmpty else { return nil }
        let head = ["วันที่", "เวลา", "ประเภท", "ชื่อ", "สถานะ", "แบรนด์หรือนายจ้าง", "แพลตฟอร์ม", "รูปแบบค่าตอบแทน", "จำนวนเงิน (บาท)", "การรับเงิน", "ลิงก์โพสต์", "ยอดวิว", "โน้ต"].map { Cell.text($0) }
        // the mark at the start lets Excel read Thai
        let csv = "\u{FEFF}" + ([head] + rows).map { $0.map(\.csv).joined(separator: ",") }.joined(separator: "\r\n")
        let to = URL.temporaryDirectory.appending(path: "edity-planner-\(month).csv")
        try Data(csv.utf8).write(to: to, options: .atomic)
        return to
    }

    private enum Cell {
        case text(String?), number(Double?)
        var csv: String {
            switch self {
            case .number(let n): return n.map { $0 == $0.rounded() ? String(Int($0)) : String($0) } ?? ""
            case .text(let t):
                var s = t ?? ""
                // no formula can start a cell
                if let c = s.first, "=+-@\t\r".contains(c) { s = "'" + s }
                return s.contains(where: { "\",\r\n".contains($0) }) ? "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\"" : s
            }
        }
    }
}
