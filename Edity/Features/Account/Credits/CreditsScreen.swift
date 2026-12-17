import SwiftUI

/// The credits that are left, what work costs, and where they went.
struct CreditsScreen: View {
    @State private var summary = Loader<CreditSummary> { try await API.get("/v1/credits") }
    @State private var history = Loader<History> { try await API.get("/v1/credits/history") }
    @State private var session = Session.shared
    @State private var all = false
    struct History: Decodable { var entries: [CreditEntry] }
    private static let first = 8

    var body: some View {
        Screen("เครดิต", refresh: { await read() }) {
            if session.ready, !session.signedIn {
                Card { EmptyNote(.coin, "เข้าสู่ระบบเพื่อดูเครดิต", "เครดิตใช้ตอนให้ AI ทำงาน ตัดต่อเองใน Editor และเทมเพลตฟรีไม่ใช้เครดิต", button: "เข้าสู่ระบบ") { Router.shared.signIn { Task { await read() } } } }
            } else {
                Load(summary) { s in balance(s); CreditPrices(summary: s, pro: session.isPro) } skeleton: { CardBones(count: 2, height: 190) }
                Card {
                    CardHead("ประวัติการใช้")
                    Load(history) { h in entries(h.entries) }
                }
            }
        }
        .onPaid(.credits) { await read() }
        .onPaid(.proPlan) { await read() }
    }

    private func read() async { await summary.load(); await history.load(); await session.refresh() }

    private func balance(_ s: CreditSummary) -> some View {
        let left = Int(s.credits), clips = s.typical.clip > 0 && left > 0 ? Int(s.credits / s.typical.clip) : 0
        return Card(.sky, spacing: 4) {
            Text(s.status == "trial" ? "เครดิต" : "เครดิตคงเหลือ").font(.app(.label, .medium)).foregroundStyle(.n700)
            if s.status == "trial" {
                Text("ทดลองใช้ฟรี").font(.app(.title, .semibold)).foregroundStyle(.ink)
                Text("บัญชีนี้ใช้ AI ได้โดยไม่หักเครดิต ประวัติบนหน้านี้บอกว่าแต่ละงานจะใช้กี่เครดิตถ้าคิดตามปกติ").font(.app(.small)).foregroundStyle(.n700)
            } else {
                Text(Fmt.number(s.credits)).font(.app(.hero, .semibold)).monospacedDigit().foregroundStyle(left <= 0 ? .bad : .ink)
                Text(s.status == "suspended" ? "บัญชีนี้ถูกพักการใช้ AI ไว้ ติดต่อทีม Edity เพื่อเปิดใช้อีกครั้ง"
                    : left <= 0 ? (AppConfig.shared.digitalSales ? "เครดิตหมดแล้ว เติมเครดิตเพื่อให้ AI ทำงานต่อ" : "เครดิตหมดแล้ว")
                    : clips > 0 ? "พอให้ AI ตัดคลิปได้อีกราว \(clips) คลิป" : "เหลือพอสำหรับงานเล็ก เช่น ขอแก้คลิปหรือทำรูปประกอบ")
                    .font(.app(.small)).foregroundStyle(.n700)
                if s.status == "suspended" { Button("ติดต่อทีม Edity") { Router.shared.go(.support) }.buttonStyle(.lineLarge).padding(.top, 14) }
                else if AppConfig.shared.digitalSales { Button("เติมเครดิต") { Router.shared.sheet = .topUp }.buttonStyle(PillStyle(kind: left <= 0 ? .ink : .line, large: true)).padding(.top, 14) }
            }
        }
    }

    @ViewBuilder private func entries(_ rows: [CreditEntry]) -> some View {
        if rows.isEmpty { Text("ยังไม่มีรายการ ให้ AI ตัดคลิปแรกแล้วจะเห็นว่าใช้ไปกี่เครดิต").font(.app(.small)).foregroundStyle(.ink2) }
        else {
            Rows(all ? rows : Array(rows.prefix(Self.first))) { r in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) { Text(r.title).font(.app(.body)).foregroundStyle(.ink); Text(Fmt.thai(r.at)).font(.app(.small)).foregroundStyle(.ink2) }.frame(maxWidth: .infinity, alignment: .leading)
                    Text(r.amount).font(.app(.body, .medium)).foregroundStyle(r.credits > 0 ? .good : r.free ? .ink2 : .ink)
                }
                .monospacedDigit().padding(.vertical, 10).accessibilityElement(children: .combine)
            }
            if rows.count > Self.first, !all { Button("ดูทั้งหมด \(rows.count) รายการ") { withAnimation(.move) { all = true } }.buttonStyle(.line) }
        }
    }
}

extension CreditEntry {
    private static let words = ["clip": "ให้ AI ตัดคลิป", "template": "ให้ AI วางเทมเพลต", "revise": "ขอแก้คลิป", "image": "รูปประกอบ", "style": "อ่านสไตล์จากคลิปตัวอย่าง", "match": "ให้ AI หาครีเอเตอร์", "script": "เขียนบทและช่วงเปิดคลิป", "hooks": "ทำช่วงเปิด 3 แบบ", "lemon8": "แปลงเป็นโพสต์ Lemon8", "writing": "ช่วยร่างข้อความ", "grant": "ได้รับเครดิต"]
    var title: String { (what == "grant" ? note : nil) ?? Self.words[what] ?? "งาน AI" }
    var amount: String { free ? "ฟรี (ปกติ \(Int(abs(credits))))" : credits > 0 ? "+\(Fmt.number(credits))" : credits == 0 ? "น้อยกว่า 1" : "-\(Fmt.number(-credits))" }
}

/// about how many credits each kind of work takes
struct CreditPrices: View {
    let summary: CreditSummary
    let pro: Bool

    private var lines: [(String, String)] {
        let t = summary.typical
        func n(_ v: Double) -> String { Fmt.number(v) }
        var l: [(String, String)] = []
        if let best = t.tiers?["pro"], let fair = t.tiers?["balanced"] {
            l.append((pro && (summary.proDiscountPct ?? 0) > 0 ? "ตัดคลิป โหมดละเอียด (ลด \(Int(summary.proDiscountPct!))%)" : "ตัดคลิป โหมดละเอียด", n(best.clip)))
            l.append(("ตัดคลิป โหมดสมดุล", n(fair.clip)))
            l.append(("ตัดตามคลิปต้นแบบ ละเอียด / สมดุล", "\(n(best.clipWithReference)) / \(n(fair.clipWithReference))"))
        } else { l.append(("ให้ AI ตัดคลิปหนึ่งคลิป", n(t.clip))); l.append(("ตัดตามคลิปต้นแบบ", n(t.clipWithReference))) }
        return l + [("ให้ AI วางเทมเพลต", n(t.template)), ("รูปประกอบที่ AI วาด หนึ่งรูป", n(t.image)), ("ขอแก้คลิป หนึ่งครั้ง", n(t.revise))]
    }

    var body: some View {
        Card {
            CardHead("งานหนึ่งใช้กี่เครดิต", sub: "เครดิตใช้เฉพาะตอนให้ AI ทำงาน คิดตามงานที่ทำสำเร็จ งานที่ไม่สำเร็จไม่คิด ตัดต่อเองใน Editor และเทมเพลตฟรีไม่ใช้เครดิต")
            VStack(spacing: 0) { ForEach(lines, id: \.0) { Pair($0.0, "ราว \($0.1)") } }
            Text("ตัวเลขเป็นค่าโดยประมาณ คลิปยาวหรือคำสั่งละเอียดใช้มากกว่านี้ งานที่เริ่มแล้วจะทำจนจบแม้เครดิตจะหมดระหว่างทาง").font(.app(.small)).foregroundStyle(.ink2)
        }
    }
}
