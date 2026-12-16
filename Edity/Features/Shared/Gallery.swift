#if DEBUG
import SwiftUI

/// Every shared piece on one screen, to look at while building: `edity://gallery` in a debug build.
struct GalleryScreen: View {
    @State private var text = ""
    @State private var price = 3500.0
    @State private var side = 0
    @State private var on = true
    @State private var picked = "a"
    @State private var chips: Set<String> = ["บิวตี้"]

    var body: some View {
        Screen("ชิ้นส่วนทั้งหมด", sub: "ดูได้เฉพาะรุ่นทดสอบ") {
            Segmented([(0, "รับงาน"), (1, "จ้างงาน")], value: $side)
            ChipRow { ForEach(["บิวตี้", "แฟชั่น", "อาหาร", "ท่องเที่ยว", "แม่และเด็ก"], id: \.self) { c in Chip(c, on: chips.contains(c)) { chips.formSymmetricDifference([c]) } } }
            Card {
                CardHead("หัวข้อการ์ด", sub: "ช่วยอธิบายหนึ่งบรรทัด") {}
                TextInput("ชื่อ", text: $text, prompt: "เช่น มายด์", help: "แสดงกับนายจ้าง", limit: 60)
                TextInput("รายละเอียด", text: $text, prompt: "พิมพ์ได้หลายบรรทัด", lines: 3...6)
                NumberInput("ราคา", value: $price, unit: "บาท")
                SwitchRow("เปิดรับงาน", sub: "นายจ้างค้นเจอคุณ", on: $on)
                ChipWrap { ForEach(["TikTok", "Instagram", "YouTube", "Lemon8"], id: \.self) { c in Chip(c, on: chips.contains(c)) { chips.formSymmetricDifference([c]) } } }
            }
            OptionBox(title: "ละเอียดระดับโปร", text: "ตรวจงานทุกขั้น เหมาะกับงานลูกค้า", foot: "ประมาณ 39 เครดิต", on: picked == "a") { picked = "a" }
            OptionBox(title: "สมดุล", text: "ตัดไว ประหยัดเครดิต", on: picked == "b") { picked = "b" }
            Card(.sky) { Pair("ค่าจ้าง", "฿3,500"); Pair("ค่าบริการ", "฿175"); Hairline(); Pair("ยอดจ่าย", "฿3,675", strong: true) }
            Card { Row(.receipt, "ออเดอร์", sub: "รอตรวจร่าง", action: {}, trailing: { Tag("รอคุณ", .sky) }); Hairline(); Row("Glow Lab", sub: "ร้านสกินแคร์", action: {}, media: { Avatar("Glow Lab") }) }
            Flow { Tag("ปกติ"); Tag("ฟ้า", .sky); Tag("ผ่าน", .good); Tag("ไม่ผ่าน", .bad); Tag("ระวัง", .warn); Tag("หมึก", .ink); SampleTag() }
            Note("ชอบซับขาวขอบดำ ไม่ใส่กล่อง", icon: .checklist); Note("สลิปนี้ใช้ไปแล้ว ลองรูปอื่น", .bad)
            HStack { Button("บันทึก") { Toast.show("บันทึกแล้ว") }.buttonStyle(.ink); Button("ยกเลิก") { Toast.show("ติดต่อเซิร์ฟเวอร์ไม่ได้", .bad) }.buttonStyle(.line); Button("ลบ") {}.buttonStyle(.danger) }
            Card { EmptyNote(.folder, "ยังไม่มีคลิป", "คลิปที่บันทึกจะอยู่ที่นี่", button: "อัปโหลดคลิป") {} }
            Card { RowSkeleton(rows: 2) }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72))], spacing: 16) { ForEach(DuoIcon.allCases, id: \.self) { i in VStack { Duo(i, 32); Text(i.rawValue).font(.app(.tiny)).foregroundStyle(.ink2) } } }
        } trailing: { RoundButton("plus", "เพิ่ม", ink: true) {} } bottom: { ActionButton("ตกลงตามนี้", note: "ราว 30 เครดิต") { try await Task.sleep(for: .seconds(1)) } }
    }
}
#endif
