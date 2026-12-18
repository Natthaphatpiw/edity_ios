import SwiftUI

/// A creator's year in money. Totals, jobs and late payments are for everyone; papers, the 50 ทวิ folder,
/// the per-month numbers and the spreadsheet are part of Pro (the API holds the same line).
struct FinanceScreen: View {
    @State private var year: Int
    @State private var book: Loader<FinanceSummary>
    @State private var open: Open?
    @State private var sharing: ShareThing?
    @State private var packing = false

    private enum Open: Identifiable {
        case papers(PlannerItem), money(PlannerItem, paid: Bool), remind(PlannerItem), issuer
        var id: String { switch self { case .papers(let i): "p" + i.id; case .money(let i, _): "m" + i.id; case .remind(let i): "r" + i.id; case .issuer: "issuer" } }
    }

    init() {
        let y = Books.thisYear
        _year = State(initialValue: y)
        _book = State(initialValue: Loader { try await Self.read(y) })
    }
    private static func read(_ y: Int) async throws -> FinanceSummary { try await API.get("/v1/hub/finance/summary", ["year": String(y)]) }

    var body: some View {
        Screen("การเงินและภาษี", refresh: { await book.load() }) {
            Load(book) { f in content(f) } skeleton: { Card(.sky) { Bone(width: 90); Bone(width: 180, height: 34); Bone(height: 90) }; Card { RowSkeleton(rows: 4) } }
        } trailing: {
            if let f = book.value { RoundButton("square.and.arrow.up", "ไฟล์ Excel ของปี \(Books.be(year))") { export(f) }.disabled(nothing(f) || packing).opacity(nothing(f) || packing ? 0.42 : 1) }
        }
        .sheet(item: $open) { sheet($0).inSheet() }
        .shares($sharing)
        .onPaid(.proPlan) { await book.load() }
    }

    // MARK: moves

    private func nothing(_ f: FinanceSummary) -> Bool { f.isPro && f.paidCount == 0 && f.fromEdityThb == 0 }
    private func toPro() { afterClosing({ open = nil }) { Router.shared.go(.hubPlan) } }

    private func pick(_ y: Int) {
        guard y != year else { return }
        year = y
        // figures of another year never stay on screen while a new one loads
        book.fetch = { try await Self.read(y) }
        book.reset()
        Task { await book.load() }
    }

    private func export(_ f: FinanceSummary) {
        guard f.isPro else { return Router.shared.go(.hubPlan) }
        guard !packing else { return }
        packing = true
        Task {
            defer { packing = false }
            do {
                // the file holds every transfer of the year, also those not on screen yet
                var whole = f
                whole.payouts = try await EdityPayouts.pages(f).all()
                sharing = ShareThing(try YearFile.make(whole))
            } catch { Toast.show("ทำไฟล์ไม่สำเร็จ ลองใหม่อีกครั้ง", .bad) }
        }
    }

    @ViewBuilder private func sheet(_ o: Open) -> some View {
        if let f = book.value {
            switch o {
            case .papers(let i): PaperSheet(item: i, tax: f.taxInfo, saved: { await book.load() }, notPaidYet: { open = .money(i, paid: true) }, noIssuer: { open = .issuer })
            case .money(let i, let paid): JobMoneySheet(item: i, isPro: f.isPro, paid: paid, saved: { await book.load() }, toPro: toPro)
            case .remind(let i): ReminderPanel(item: i, tax: f.taxInfo)
            case .issuer: IssuerSheet(f.taxInfo) { t in var n = f; n.taxInfo = t; book.set(n); Toast.show("บันทึกแล้ว") }
            }
        }
    }

    // MARK: what it shows

    @ViewBuilder private func content(_ f: FinanceSummary) -> some View {
        total(f)
        let late = f.overdue30 + f.overdue15
        if !late.isEmpty { LateMoney(items: late, ask: { open = .remind($0) }, paid: { open = .money($0, paid: true) }) }
        jobs(f)
        if !f.payouts.isEmpty { EdityPayouts(f) { open = .issuer } }
        if f.isPro {
            if !f.byMonth.isEmpty { MonthsCard(months: f.byMonth) }
            if !f.byBrand.isEmpty { ClientsCard(clients: f.byBrand) }
        } else {
            Card {
                CardHead("สรุปทั้งปีและเอกสารอยู่ในแพ็กเกจ Pro", sub: "รายได้รายเดือน ลูกค้ารายไหนจ่ายเร็ว ออกใบเสนอราคา ใบแจ้งหนี้ ใบเสร็จ เก็บใบ 50 ทวิ และไฟล์ Excel ไว้ใช้ตอนยื่นภาษี")
                Button("ดูแพ็กเกจ Pro") { Router.shared.go(.hubPlan) }.buttonStyle(.line)
            }
        }
        IssuerCard(tax: f.taxInfo) { open = .issuer }
        Text("ตัวเลขทั้งหมดมาจากรายการที่คุณบันทึก นับตามวันที่ได้รับเงิน ใช้ประกอบการยื่นภาษีได้ แต่ควรตรวจกับนักบัญชีหรือกรมสรรพากรก่อนยื่นจริง").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
    }

    /// the year in one look: what reached the account, then how it got there and what is still out
    private func total(_ f: FinanceSummary) -> some View {
        let noDoc = f.items.filter { $0.pay == .paid && ($0.whtPct ?? 0) > 0 && $0.taxDoc == nil }.count
        let years = Set([year, Books.thisYear] + f.years.map { Int($0) }).sorted(by: >)
        return Card(.sky, spacing: 4) {
            HStack {
                Text("รับสุทธิ").font(.app(.label, .medium)).foregroundStyle(.n700)
                Spacer()
                Menu { Picker("ปีภาษี", selection: Binding { year } set: { pick($0) }) { ForEach(years, id: \.self) { Text("ปี \(Books.be($0))").tag($0) } } } label: {
                    HStack(spacing: 6) { Text("ปี \(Books.be(year))").font(.app(.label, .medium)).monospacedDigit(); Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold)) }
                        .foregroundStyle(.ink).padding(.horizontal, 14).frame(minHeight: Metrics.touch).background(.white, in: .capsule).lift()
                }
                .accessibilityLabel("ปีภาษี \(Books.be(year))")
            }
            Text(Fmt.baht(f.netThb)).oneLine().font(.app(.hero, .semibold)).monospacedDigit().foregroundStyle(.ink).contentTransition(.numericText())
            VStack(spacing: 0) {
                figure("รอโอน", f.pendingThb, f.pendingCount > 0 ? "\(Int(f.pendingCount)) งาน" : "ไม่มีค้าง")
                Hairline()
                figure("รายได้ก่อนหักภาษี", f.grossThb, f.paidCount > 0 ? "ได้รับแล้ว \(Int(f.paidCount)) งาน" : "ยังไม่มีงานที่ได้รับเงิน")
                Hairline()
                figure("ถูกหัก ณ ที่จ่าย", f.whtThb, noDoc > 0 ? "ยังขาดใบ 50 ทวิ \(noDoc) งาน" : f.whtThb > 0 ? "มีใบ 50 ทวิ ครบ" : "ไม่มีรายการที่ถูกหัก")
            }
            .padding(.top, 6)
            if f.fromEdityThb > 0 { Text("ยังไม่รวมเงินจาก Edity \(Fmt.baht(f.fromEdityThb)) ที่โอนในปีนี้ ดูรายการด้านล่าง ไฟล์ Excel รวมให้แล้ว").font(.app(.small)).foregroundStyle(.n700) }
        }
    }
    private func figure(_ name: String, _ n: Double, _ note: String) -> some View {
        Beside(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 1) { Text(name).font(.app(.label)).foregroundStyle(.ink); Text(note).font(.app(.small)).foregroundStyle(.n700) }.frame(maxWidth: .infinity, alignment: .leading)
            Text(Fmt.baht(n)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
        }
        .padding(.vertical, 10).accessibilityElement(children: .combine)
    }

    private func jobs(_ f: FinanceSummary) -> some View {
        Card {
            CardHead("งานปี \(Books.be(Int(f.year)))")
            if f.items.isEmpty {
                EmptyNote(.coin, "ยังไม่มีงานที่มีค่าจ้างในปี \(Books.be(Int(f.year)))", "เพิ่มงานหรือรายรับในแพลนเนอร์แล้วใส่ยอดเงิน งานนั้นจะขึ้นที่นี่พร้อมออกเอกสารได้", button: "เปิดแพลนเนอร์") { Router.shared.go(.planner) }
            } else {
                Rows(f.items) { it in MoneyRow(item: it, papers: { if f.isPro { open = .papers(it) } else { Router.shared.go(.hubPlan) } }, money: { open = .money(it, paid: false) }) }
            }
        }
    }
}

/// one job: what reached or will reach the account, and the two things to do with it
private struct MoneyRow: View {
    let item: PlannerItem
    let papers: () -> Void, money: () -> Void
    private var taken: Bool { (item.whtPct ?? 0) > 0 }
    private var state: String { item.pay == .paid ? "ได้รับเงิน \(Fmt.thai(item.moneyDay))" : item.pay == .waiting ? "รอโอน" : "ยังไม่ตกลงกัน ไม่นับในยอดรวม" }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Beside(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                    FactLine(item.brand, state, taken ? "หัก \(pct(item.whtPct!))" : nil, taken && item.taxDoc == nil ? "ยังไม่มีใบ 50 ทวิ" : nil)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                EndColumn(spacing: 0) {
                    Text(Fmt.baht(item.amount - item.withheld)).oneLine().font(.app(.lead, .semibold)).foregroundStyle(.ink)
                    if item.withheld > 0 { Text("จาก \(Fmt.baht(item.amount))").font(.app(.small)).foregroundStyle(.ink2) }
                }
                .monospacedDigit()
            }
            .accessibilityElement(children: .combine)
            Flow(spacing: 8) {
                Button("ออกเอกสาร", action: papers).buttonStyle(.lineSmall)
                Button("เงินและภาษี", action: money).buttonStyle(.lineSmall)
                if let doc = item.taxDoc { Link("เปิดใบ 50 ทวิ", destination: doc).buttonStyle(.lineSmall) }
            }
        }
        .padding(.vertical, 12)
    }
}
