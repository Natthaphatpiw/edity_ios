import SwiftUI

/// The post itself: the name it goes out under, the words, the pictures. What the AI can do for it stands under them.
struct JobWordsPart: View {
    @Bindable var d: JobDraft
    /// the AI writes from the product, which is asked for in another card
    let needsProduct: () -> Void
    @State private var picking = false
    @State private var pasting = false

    var body: some View {
        Card(spacing: 18) {
            name
            TextInput("หัวข้อ", text: $d.f.title, prompt: "เช่น หาครีเอเตอร์รีวิวเซรั่มวิตามินซี สายผิวแพ้ง่าย", error: d.bad[.title], lines: 1...3, limit: 100) { d.problems[.title] }.id(JobDraft.Spot.title)
            VStack(alignment: .leading, spacing: 0) {
                TextInput("เล่างานให้ครีเอเตอร์ฟัง", text: $d.f.body, prompt: "กำลังหาครีเอเตอร์แบบไหน อยากให้ใครดู\nอยากได้คลิปแนวไหน โทนแบบไหน\nมีอะไรที่ต้องรู้ก่อนรับงาน", error: d.bad[.body], lines: 7...24, limit: 1500) { d.problems[.body] }.id(JobDraft.Spot.body)
                ComplianceHints(text: d.f.title + "\n" + d.f.body)
            }
            PictureRow(d: d)
            VStack(alignment: .leading, spacing: 8) {
                Flow(spacing: 8) {
                    Button(d.pictures.isEmpty ? "ใส่รูป" : "รูป \(d.pictures.count)/\(JobDraft.maxPictures)", systemImage: "photo.badge.plus") { picking = true }.buttonStyle(.lineSmall).disabled(d.room <= 0).accessibilityLabel("ใส่รูป").accessibilityValue("\(d.pictures.count) จาก \(JobDraft.maxPictures)")
                    ActionButton("ให้ AI เขียนให้", busy: "กำลังเขียน", style: PillStyle(kind: .sky, small: true)) { do { try await d.write() } catch let e as Unready { needsProduct(); throw e } }
                    Button("วางโพสต์เดิม") { pasting = true }.buttonStyle(.lineSmall)
                }
                Text("AI เขียนจากสินค้าและจุดขายด้านล่าง ใช้เครดิตตามจริง แก้ได้ทุกช่อง").font(.app(.small)).foregroundStyle(.ink2)
            }
            if d.ai != nil || d.read { answer }
        }
        .mediaPicker($picking, kinds: [.image], limit: max(1, d.room)) { files in withAnimation(.move) { d.add(files) } }
        .sheet(isPresented: $pasting) { OldPostPanel(d: d) }
    }

    @ViewBuilder private var name: some View {
        if let e = d.employer {
            HStack(spacing: 12) {
                Avatar(e.name, image: e.logo)
                PersonName(e.name, verified: e.verified).frame(maxWidth: .infinity, alignment: .leading)
                TextLink("แก้ไขข้อมูล") { Router.shared.go(.employerProfile) }
            }
        } else if d.loaded {
            TextInput("ชื่อร้านหรือแบรนด์", text: $d.f.brandName, help: "ครีเอเตอร์เห็นชื่อนี้บนประกาศ ครั้งต่อไปจะใช้ชื่อเดียวกัน", error: d.bad[.brandName], limit: 60) { d.problems[.brandName] }.textContentType(.organizationName).id(JobDraft.Spot.brandName)
        } else { HStack(spacing: 12) { Bone(width: 44, height: 44, radius: 22); Bone(width: 150) }.accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลดชื่อนายจ้าง") }
    }

    private var answer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(d.read ? "แยกลงช่องให้แล้ว ตรวจและเติมช่องที่โพสต์เดิมไม่ได้บอก" : "เขียนให้แล้ว อ่านและแก้ก่อนลงประกาศ").font(.app(.small, .medium)).foregroundStyle(.ink)
            if let w = d.ai?.complianceWarnings, !w.isEmpty { Points(w, step: .small) }
            if d.before != nil { TextLink("เอาที่ฉันเขียนไว้กลับมา") { withAnimation(.move) { d.undo() } }.padding(.vertical, 6) }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
    }
}

/// what the product is and what to say about it
struct JobProductFields: View {
    @Bindable var d: JobDraft
    /// what is sold, without the two kinds of work that are not a product
    private let categories = Labels.marketCategories.items.filter { !["ugc", "live"].contains($0.id) }.map { (MarketCategory(rawValue: $0.id), $0.label) }
    var body: some View {
        TextInput("ชื่อสินค้าหรือบริการ", text: $d.f.product, prompt: "เช่น เซรั่มวิตามินซี 30 มล.", error: d.bad[.product], limit: 120) { d.problems[.product] }.id(JobDraft.Spot.product)
        MenuInput("หมวดสินค้า", categories, value: $d.f.category)
        VStack(alignment: .leading, spacing: 0) {
            TextInput("จุดขายที่อยากให้พูด (ไม่บังคับ)", text: $d.f.sellingPoints, prompt: "ซึมไว ไม่เหนียว\nผิวแพ้ง่ายใช้ได้", help: "บรรทัดละ 1 ข้อ เรียงจากสำคัญที่สุด", lines: 3...8)
            ComplianceHints(text: d.f.product + "\n" + d.f.sellingPoints)
        }
        SwitchRow("ส่งสินค้าให้ครีเอเตอร์", sub: d.f.dealType == .barter ? "งานแลกสินค้าต้องส่งสินค้าให้เสมอ" : "เปิดแล้วกำหนดส่งจะเริ่มนับตอนครีเอเตอร์ได้รับของ", on: $d.f.sendsProduct).disabled(d.f.dealType == .barter)
    }
}
