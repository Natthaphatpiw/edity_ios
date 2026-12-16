import SwiftUI

/// What to tell Edity in one's own words, with sentences to borrow while it is empty.
struct NotePart: View {
    @FocusState.Binding var typing: Bool
    @State private var desk = CutDesk.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(desk.order.follows ? "บอกเพิ่มได้" : "อยากได้คลิปแบบไหน").font(.app(.body, .medium)).foregroundStyle(.ink) + Text(desk.order.follows ? " ไม่บังคับ" : " ไม่พิมพ์ก็ได้").font(.app(.small)).foregroundStyle(.ink2)
            HStack(alignment: .top, spacing: 10) {
                Duo(.pen, 22)
                TextField("", text: $desk.order.brief, prompt: Text(desk.order.follows ? "เช่น ขอสั้นลงเหลือ 30 วิ" : "เช่น ตัดรีวิวน้ำหอมให้วัยรุ่น เน้นว่ากลิ่นติดทน ใส่ราคา 290 บาท ปิดท้ายชวนกดตะกร้า").foregroundStyle(.muted), axis: .vertical)
                    .lineLimit(desk.order.follows ? 1...6 : 3...10).focused($typing).accessibilityLabel(desk.order.follows ? "อยากบอกอะไรเพิ่ม" : "อยากได้คลิปแบบไหน")
            }
            .fieldBox()
            if let hint { Text(hint).font(.app(.small)).foregroundStyle(.ink2) }
            if !desk.order.follows, desk.order.words.isEmpty {
                Text("ตัวอย่างที่กดใช้ได้เลย").font(.app(.small, .medium)).foregroundStyle(.ink).padding(.top, 2)
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(CutOrder.examples, id: \.self) { e in
                            Button { Haptic.pick(); desk.order.brief = e } label: {
                                Text(e).font(.app(.small)).foregroundStyle(.n700).multilineTextAlignment(.leading).frame(width: 216, alignment: .topLeading).frame(maxHeight: .infinity, alignment: .top).padding(14)
                                    .background(.n100, in: .rect(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(Press())
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true).padding(.horizontal, Metrics.gutter)
                }
                .scrollIndicators(.hidden).padding(.horizontal, -Metrics.gutter)
            }
        }
    }

    private var hint: String? {
        let o = desk.order
        if !o.follows { return "ก่อนตัด Edity จะถามสั้น ๆ เช่น ระดับความกระชับ รูปแบบซับ เสียงเอฟเฟกต์ และตำแหน่งไฟล์แนบ กดเลือกหรือพิมพ์เองได้เลย" }
        if !o.pictures.isEmpty || !o.extras.isEmpty { return "Edity จะวิเคราะห์ไฟล์ที่แนบมา แล้วถามก่อนตัดว่าจะให้วางแบบไหนและช่วงไหนของคลิป" }
        return o.words.isEmpty ? nil : "มีคำสั่งเพิ่ม Edity จะถามกลับ 2–3 ข้อก่อนตัด เพื่อให้ตรงกับที่คุณต้องการ"
    }
}

/// What Edity remembers about this person, and whether this cut may use it.
struct MemoryPart: View {
    @State private var desk = CutDesk.shared
    @State private var session = Session.shared

    var body: some View {
        if let m = desk.memory, session.signedIn {
            let known = Array((m.notes + m.noticed).prefix(3))
            VStack(alignment: .leading, spacing: 10) {
                if m.enabled, !known.isEmpty {
                    HStack { Text("Edity จำได้ว่าคุณ").font(.app(.body, .medium)).foregroundStyle(.ink); Spacer(); TextLink("ดูสิ่งที่จำไว้") { Router.shared.cover = nil; Router.shared.go(to: .me, .memory) } }
                    ForEach(known, id: \.self) { Text($0).font(.app(.small)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(.vertical, 11).background(.skyTint, in: .rect(cornerRadius: 14, style: .continuous)) }
                }
                SwitchRow("ใช้ความจำของฉันกับคลิปนี้", sub: m.enabled ? "Edity ตัดตามสไตล์และกฎที่จำไว้ แล้วจดสิ่งที่คุณขอแก้ไว้ใช้ครั้งหน้า" : "ปิดอยู่ Edity จะตัดเหมือนเพิ่งรู้จักคุณ ไม่อ่านและไม่จดอะไรเพิ่ม ของเดิมที่จำไว้ยังอยู่ เปิดกลับมาใช้ได้ทุกเมื่อ", on: Binding { m.enabled } set: { desk.useMemory($0) })
            }
        } else if session.ready, !session.signedIn {
            Row(.pen, "ให้ Edity จำสไตล์ของคุณ", sub: "เข้าสู่ระบบแล้ว Edity จะจำสไตล์จากคลิปตัวอย่างและสิ่งที่คุณขอแก้ไว้ ครั้งหน้าไม่ต้องส่งคลิปตัวอย่างซ้ำ") { Router.shared.signIn() }
        }
    }
}
