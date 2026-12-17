import Charts
import SwiftUI

/// Received money month by month: what reached the account and what was taken off for tax. Part of Pro.
struct MonthsCard: View {
    let months: [FinanceSummaryByMonth]
    private struct Part: Identifiable { let month, kind: String; let amount: Double; var id: String { month + kind } }
    private var parts: [Part] { months.flatMap { [Part(month: short($0.month), kind: "รับสุทธิ", amount: $0.net), Part(month: short($0.month), kind: "ถูกหัก", amount: $0.wht)] } }
    private func short(_ key: String) -> String { Fmt.thai(key + "-01").split(separator: " ").dropFirst().first.map(String.init) ?? key }

    var body: some View {
        Card {
            CardHead("เงินที่ได้รับรายเดือน")
            if months.count > 1 {
                Chart(parts) { p in
                    BarMark(x: .value("เดือน", p.month), y: .value("บาท", p.amount), width: .fixed(18)).foregroundStyle(by: .value("ชนิด", p.kind))
                }
                .moneyChart(["รับสุทธิ", "ถูกหัก"])
                .frame(height: 210)
                // the list under it says every number
                .accessibilityHidden(true)
            }
            VStack(spacing: 0) {
                ForEach(months, id: \.month) { m in
                    if m.month != months.first?.month { Hairline() }
                    Beside(alignment: .firstTextBaseline, spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(Books.monthName(m.month)).font(.app(.body, .medium)).foregroundStyle(.ink)
                            FactLine(m.wht > 0 ? "ก่อนหัก \(Fmt.baht(m.gross))" : nil, m.wht > 0 ? "ถูกหัก \(Fmt.baht(m.wht))" : nil)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Fmt.baht(m.net)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
                    }
                    .padding(.vertical, 10).accessibilityElement(children: .combine)
                }
            }
        }
    }
}

/// who pays, how much is still out, and how fast
struct ClientsCard: View {
    let clients: [FinanceSummaryByBrand]
    private struct Part: Identifiable { let who, kind: String; let amount: Double; var id: String { who + kind } }
    private func name(_ b: FinanceSummaryByBrand) -> String { b.brand.isEmpty ? "ไม่ระบุชื่อ" : b.brand }
    private var parts: [Part] { clients.prefix(6).flatMap { [Part(who: name($0), kind: "จ่ายแล้ว", amount: $0.paid), Part(who: name($0), kind: "ค้างอยู่", amount: $0.waiting)] } }
    private func within(_ days: Double?) -> String? { days.map { $0 == 0 ? "จ่ายภายในวันเดียวกัน" : "จ่ายภายใน \(Int($0)) วัน" } }

    var body: some View {
        Card {
            CardHead("แยกตามลูกค้า", sub: "จ่ายภายใน นับเฉลี่ยจากวันที่ลงคลิปถึงวันที่ได้รับเงิน")
            if clients.count > 1 {
                Chart(parts) { p in
                    BarMark(x: .value("บาท", p.amount), y: .value("ลูกค้า", p.who), height: .fixed(16)).foregroundStyle(by: .value("ชนิด", p.kind))
                }
                .moneyChart(["จ่ายแล้ว", "ค้างอยู่"], across: true)
                .frame(height: CGFloat(min(clients.count, 6)) * 40 + 56)
                .accessibilityHidden(true)
            }
            VStack(spacing: 0) {
                ForEach(clients, id: \.brand) { b in
                    if b.brand != clients.first?.brand { Hairline() }
                    VStack(alignment: .leading, spacing: 1) {
                        Beside(alignment: .firstTextBaseline, spacing: 12) {
                            Text(name(b)).font(.app(.body, .medium)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                            Text("จ่ายแล้ว \(Fmt.baht(b.paid))").font(.app(.label, .semibold)).monospacedDigit().foregroundStyle(.ink)
                        }
                        FactLine("\(Int(b.deals)) งาน", b.waiting > 0 ? "ค้างอยู่ \(Fmt.baht(b.waiting))" : nil, within(b.avgPayDays))
                    }
                    .padding(.vertical, 10).accessibilityElement(children: .combine)
                }
            }
        }
    }
}

private extension View {
    /// two colours with their names, quiet lines, short baht on the axis
    func moneyChart(_ names: [String], across: Bool = false) -> some View {
        chartForegroundStyleScale(domain: names, range: [Color.viz1, .viz2])
            .chartLegend(position: .top, alignment: .leading, spacing: 12)
            .chartXAxis { AxisMarks { v in if across { AxisGridLine().foregroundStyle(Color.hairline) }; AxisValueLabel { label(v, short: across) } } }
            .chartYAxis { AxisMarks(position: .leading) { v in if !across { AxisGridLine().foregroundStyle(Color.hairline) }; AxisValueLabel { label(v, short: !across) } } }
    }
    private func label(_ v: AxisValue, short: Bool) -> some View {
        Text(short ? v.as(Double.self).map(Fmt.count) ?? "" : v.as(String.self) ?? "").font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(1)
    }
}
