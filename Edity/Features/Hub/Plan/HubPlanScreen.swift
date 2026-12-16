import SwiftUI

/// Creator Hub's plan. Every figure comes from the server's plan table and the account's own work.
struct HubPlanScreen: View {
    @State private var state = Loader<PlanState> { try await API.get("/v1/hub/plan") }

    var body: some View {
        Screen("แพ็กเกจ", refresh: { await state.load() }) {
            Load(state) { s in
                if let free = s.plans["free"], let pro = s.plans["pro"] { content(s, free, pro) }
            } skeleton: { Card(.sky) { Bone(width: 90); Bone(width: 170, height: 30); Bone(height: 80) }; Card { RowSkeleton(rows: 5) } }
        }
        .onPaid(.proPlan) { await state.load() }
    }

    @ViewBuilder private func content(_ s: PlanState, _ free: PlanInfo, _ pro: PlanInfo) -> some View {
        let isPro = s.plan == .pro
        Text("Pro \(Fmt.baht(pro.priceThb)) ต่อเดือน ค่าบริการรับงานลดจาก \(pct(free.creatorFeePct ?? 0)) เหลือ \(pct(pro.creatorFeePct ?? 0)) และได้เครื่องมือส่งงานลูกค้าครบชุด").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
        now(s, pro, isPro)
        if !isPro, let a = free.creatorFeePct, let b = pro.creatorFeePct, a > b { PlanSavings(real: s.feeMath?.monthlyOrderVolume ?? 0, price: pro.priceThb, gap: a - b, credits: pro.monthlyCredits) }
        PlanTable(free: free, pro: pro)
        InviteFriends()
    }

    /// what the account has now
    private func now(_ s: PlanState, _ pro: PlanInfo, _ isPro: Bool) -> some View {
        let config = AppConfig.shared, st = s.storage
        return Card(.sky) {
            VStack(alignment: .leading, spacing: 0) {
                Text("ตอนนี้คุณใช้").font(.app(.small)).foregroundStyle(.n700)
                Text(isPro ? "Edity Pro" : "แพ็กเกจฟรี").font(.app(.hero, .semibold)).foregroundStyle(.ink)
            }
            .accessibilityElement(children: .combine)
            VStack(alignment: .leading, spacing: 8) {
                if isPro {
                    Text((s.until ?? "").isEmpty ? "ไม่มีวันหมดอายุ" : "ใช้ได้ถึง \(Fmt.thai(s.until))")
                    if let next = s.nextCreditsAt, !next.isEmpty { Text("ได้อีก \(Int(pro.monthlyCredits)) เครดิต วันที่ \(Fmt.thai(next))") }
                }
                Text("คลังวิดีโอใช้ไป \(Fmt.bytes(st.usedBytes)) จาก \(Fmt.bytes(st.limitBytes)) (\(Int(st.videos))" + ((st.maxVideos ?? 0) > 0 ? " จาก \(Int(st.maxVideos!))" : "") + " คลิป)")
                if st.limitBytes > 0 { Meter(st.usedBytes / st.limitBytes) }
            }
            .font(.app(.label)).monospacedDigit().foregroundStyle(.n700)
            if config.digitalSales {
                VStack(spacing: 10) {
                    // an account with no end date has nothing to renew
                    if !isPro { Button("สมัคร Pro \(Fmt.baht(pro.priceThb))") { buy() }.buttonStyle(.inkLarge) } else if !(s.until ?? "").isEmpty { Button("ต่ออายุ 30 วัน \(Fmt.baht(pro.priceThb))") { buy() }.buttonStyle(.lineLarge) }
                    Button("เติมเครดิต AI") { Router.shared.sheet = .topUp }.buttonStyle(.lineLarge)
                }
                .padding(.top, 4)
                if !isPro { Text("จ่ายทีละเดือน ไม่ต่ออายุเอง" + (pro.monthlyCredits > 0 ? " ได้ \(Int(pro.monthlyCredits)) เครดิตทันที" : "")).font(.app(.small)).foregroundStyle(.n700) }
            } else if !config.payments { Text("ตอนนี้ยังไม่เปิดรับชำระเงิน แพ็กเกจฟรีใช้ได้ตามปกติ").font(.app(.small)).foregroundStyle(.n700) }
            TextLink("ดูเครดิตคงเหลือและประวัติการใช้") { Router.shared.go(.credits) }
        }
    }
    private func buy() { Router.shared.sheet = .checkout(.proPlan, itemId: "") }
}

/// what differs, worked out from the plan table; a row that is the same on both sides is left out
private struct PlanTable: View {
    private enum Cell: Equatable { case yes, no, text(String) }
    private struct Line: Identifiable { let id: String; let free, pro: Cell; init(_ id: String, _ free: Cell, _ pro: Cell) { self.id = id; self.free = free; self.pro = pro } }
    let free: PlanInfo, pro: PlanInfo
    @Environment(\.dynamicTypeSize) private var size

    private var lines: [Line] {
        func both(_ name: String, _ f: (PlanInfo) -> Cell) -> Line { Line(name, f(free), f(pro)) }
        func monthly(_ n: Double?, _ unit: String) -> Cell { .text(n.map { $0 < 0 ? "ไม่จำกัด" : "\(Int($0)) \(unit)ต่อเดือน" } ?? "ไม่ระบุ") }
        return [
            both("ค่าบริการเมื่อมีคนจ้างผ่าน Edity") { .text(pct($0.creatorFeePct ?? 0)) },
            both("เครดิต AI ทุกเดือน") { $0.monthlyCredits > 0 ? .text("\(Int($0.monthlyCredits)) เครดิต") : .no },
            both("ส่วนลดเมื่อใช้ AI โหมดโปร") { ($0.proAiDiscountPct ?? 0) > 0 ? .text(pct($0.proAiDiscountPct!)) : .no },
            both("คิดสคริปต์และเช็กคำเสี่ยง") { monthly($0.scriptsPerMonth, "ครั้ง") },
            both("ลิงก์ให้ลูกค้าตรวจร่าง") { monthly($0.reviewLinksPerMonth, "ลิงก์") },
            both("คลังวิดีโอ") { .text(Fmt.bytes($0.storageBytes) + (($0.maxVideos ?? 0) > 0 ? " หรือ \(Int($0.maxVideos!)) คลิป" : "")) },
            both("สไตล์ตัดต่อที่จำไว้") { .text("\(Int($0.styleLimit ?? 0)) สไตล์") },
            Line("เทมเพลตพรีเมียม", .text("ปลดล็อกทีละชิ้นด้วยเครดิต"), .text("ใช้ได้ทุกชิ้น")),
            Line("ใบเสนอราคา ใบแจ้งหนี้ ใบเสร็จ และไฟล์สรุปปีภาษี", .no, .yes),
            Line("เก็บใบ 50 ทวิ แยกตามปี", .no, .yes),
            Line("มีเดียคิท: เห็นชื่อร้านที่เข้ามาและคลิปที่ถูกกด", .no, .yes),
            Line("หน้ามีเดียคิทและหน้าตรวจร่างไม่มีชื่อ Edity", .no, .yes),
        ].filter { $0.free != $0.pro }
    }

    var body: some View {
        Card {
            CardHead("ฟรีกับ Pro ต่างกันตรงไหน")
            if size.isAccessibilitySize { tall } else { table }
        }
    }

    private var table: some View {
        Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow { Color.clear.frame(height: 1); head("ฟรี"); head("Pro", sky: true) }.accessibilityHidden(true)
            ForEach(lines) { l in
                GridRow {
                    Text(l.id).font(.app(.small)).foregroundStyle(.ink).padding(.vertical, 11).padding(.trailing, 8).frame(maxWidth: .infinity, alignment: .leading)
                    value(l.free).frame(width: 84)
                    value(l.pro, strong: true).frame(width: 92).frame(maxHeight: .infinity).background(.noteSky)
                }
                .overlay(alignment: .top) { Hairline() }
                .accessibilityElement(children: .ignore).accessibilityLabel(l.id).accessibilityValue("ฟรี \(said(l.free)) Pro \(said(l.pro))")
            }
        }
        .clipShape(.rect(cornerRadius: 12, style: .continuous))
    }
    private func head(_ t: String, sky: Bool = false) -> some View { Text(t).font(.app(.label, sky ? .semibold : .medium)).foregroundStyle(.ink).frame(width: sky ? 92 : 84, height: 40).background(sky ? Color.noteSky : .clear) }

    private var tall: some View {
        Rows(lines) { l in
            VStack(alignment: .leading, spacing: 4) { Text(l.id).font(.app(.body, .medium)); Text("ฟรี \(said(l.free))").foregroundStyle(.ink2); Text("Pro \(said(l.pro))").font(.app(.body, .medium)) }.font(.app(.body)).foregroundStyle(.ink).padding(.vertical, 10).frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
        }
    }

    private func said(_ c: Cell) -> String { switch c { case .yes: "มี"; case .no: "ไม่มี"; case .text(let t): t } }
    @ViewBuilder private func value(_ c: Cell, strong: Bool = false) -> some View {
        Group {
            if c == .yes { Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(.good) }
            else { Text(said(c)).font(.app(.small, strong ? .medium : .regular)).foregroundStyle(strong ? .ink : c == .no ? .muted : .ink2) }
        }
        .monospacedDigit().multilineTextAlignment(.center).padding(.horizontal, 6).padding(.vertical, 11)
    }
}

/// does the lower fee pay for the plan? Starts from the account's real orders; empty for someone new
private struct PlanSavings: View {
    let real: Double, price: Double, gap: Double, credits: Double
    @State private var typed: Double?
    private var volume: Double { typed ?? real }
    private var saved: Double { (volume * gap / 100).rounded() }

    var body: some View {
        Card(spacing: 16) {
            CardHead("รับงานผ่าน Edity เดือนละ \(Fmt.baht((price * 100 / gap).rounded(.up))) ขึ้นไป ค่าบริการที่ลดลงคุ้มค่าแพ็กเกจ")
            NumberInput("ค่าจ้างที่คุณรับผ่าน Edity ต่อเดือน", value: Binding { volume } set: { typed = $0 }, unit: "บาท", help: real > 0 && typed == nil ? "จากงานจริงของคุณใน 30 วันล่าสุด" : "ใส่ตัวเลขของคุณเอง")
            if volume > 0 {
                VStack(alignment: .leading, spacing: 0) {
                    Pair("ค่าบริการลดลง", Fmt.baht(saved), strong: true)
                    if saved == price { Text("เท่ากับค่าแพ็กเกจพอดี") } else { Pair(saved > price ? "หักค่าแพ็กเกจแล้วเหลือเพิ่ม" : "ยังน้อยกว่าค่าแพ็กเกจ", Fmt.baht(abs(saved - price))) }
                    if credits > 0 { Text("ยังไม่นับ \(Int(credits)) เครดิต AI ที่ได้ทุกเดือน") }
                }
                .font(.app(.small)).foregroundStyle(.ink2)
            } else { Text("ใส่ยอดเพื่อดูว่าค่าบริการต่างกันเท่าไร").font(.app(.small)).foregroundStyle(.ink2) }
        }
    }
}
