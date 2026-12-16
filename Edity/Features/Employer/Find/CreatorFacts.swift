import SwiftUI

extension CreatorCard {
    /// things worth checking before hiring this person, read from the profile, at most three
    func checks(budget: Double?) -> [String] {
        var out: [String] = []
        if availability == "closed" { out.append("ตอนนี้ปิดรับงานอยู่ ถามก่อนว่าเริ่มได้เมื่อไร") }
        if let budget, budget > 0, rateFrom > budget { out.append("ราคาเริ่มต้น \(Fmt.baht(rateFrom)) สูงกว่างบที่ตั้งไว้") }
        if let top = platforms.top, top.followers >= 5000, top.avgViews > 0, top.avgViews / top.followers < 0.03 {
            out.append("ยอดดูเฉลี่ยราว \(String(format: "%.1f", top.avgViews / top.followers * 100))% ของผู้ติดตาม ขอดูสถิติย้อนหลัง 28 วันก่อนตกลงราคา")
        }
        if let top = platforms.top, (top.url ?? "").isEmpty { out.append("ยังไม่ได้ใส่ลิงก์ช่อง ขอลิงก์มาเปิดดูคลิปจริงก่อน") }
        if completedOrders == 0 { out.append("ยังไม่เคยจบงานบน Edity ลองเริ่มจากงานเล็กหนึ่งคลิปก่อน") }
        return Array(out.prefix(3))
    }
}

/// short facts from work finished on Edity
struct CreatorFactTags: View {
    let creator: CreatorCard
    var body: some View {
        Flow(spacing: 6) {
            Tag(creator.score.map { "คะแนนบน Edity \(Int($0))" } ?? "ใหม่บน Edity")
            if creator.completedOrders > 0 { Tag("จบงานแล้ว \(Fmt.number(creator.completedOrders)) งาน") }
            if creator.boosted == true { Tag("โปรโมต") }
        }
    }
}

/// what the marks beside a creator mean; closed until someone wants to know
struct CreatorFactsHelp: View {
    private let rows = [
        ("เข้ากับบรีฟ", "เทียบโปรไฟล์กับบรีฟของคุณ ไม่ได้บอกว่าใครเก่งกว่าใคร"),
        ("คะแนนบน Edity", "เต็ม 100 คิดจากรีวิวของผู้จ้าง การส่งร่างทันกำหนด และจำนวนงานที่จบบน Edity"),
        ("ใหม่บน Edity", "ยังไม่มีรีวิวหรือจบงานไม่ถึง 3 งาน จึงยังไม่มีคะแนน ไม่ได้แปลว่าทำงานไม่ดี"),
        ("โปรโมต", "ครีเอเตอร์จ่ายเพื่อให้โปรไฟล์ขึ้นก่อน ไม่มีผลกับคะแนน"),
        ("ผู้ติดตามและยอดดู", "ครีเอเตอร์กรอกเอง เปิดช่องจริงดูก่อนจ้างทุกครั้ง"),
    ]
    @State private var open = false
    var body: some View {
        TextLink("ป้ายและตัวเลขเหล่านี้หมายถึงอะไร") { open = true }
            .sheet(isPresented: $open) {
                Panel("ป้ายและตัวเลขเหล่านี้หมายถึงอะไร") {
                    VStack(alignment: .leading, spacing: 14) {
                        ForEach(rows, id: \.0) { name, text in
                            VStack(alignment: .leading, spacing: 1) { Text(name).font(.app(.body, .medium)).foregroundStyle(.ink); Text(text).font(.app(.small)).foregroundStyle(.ink2) }
                        }
                    }
                }
            }
    }
}
