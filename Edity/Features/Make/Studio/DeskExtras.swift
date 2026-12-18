import SwiftUI

/// Pictures and second clips Edity may place, each with a note on where it goes.
struct ExtrasPart: View {
    @State private var desk = CutDesk.shared
    @State private var pictures = FilePick()
    @State private var extras = FilePick()
    @State private var asking: Notes?
    @State private var making = false
    private struct Notes: Identifiable { let items: [CutOrder.Extra]; let editing: Bool; var id: String { items.map(\.id).joined() } }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            (Text("ใส่เพิ่มได้").font(.app(.body, .medium)).foregroundStyle(.ink) + Text(" ไม่บังคับ").font(.app(.small)).foregroundStyle(.ink2))
            Tray(icon: .image, title: "รูปภาพประกอบ", sub: "รูปสินค้าหรือรีวิว สูงสุด \(CutOrder.maxPictures) รูป บอกจุดที่อยากให้วางได้", info: pictureInfo, items: desk.order.pictures, max: CutOrder.maxPictures, note: { asking = .init(items: [$0], editing: true) }) {
                Button("อัปโหลดรูป") { pictures.photos = true }.buttonStyle(.lineSmall)
                Button("สร้างภาพด้วย AI") { Router.shared.needAccount { making = true } }.buttonStyle(.lineSmall)
            }
            .picksMedia($pictures, kinds: [.image], limit: CutOrder.maxPictures - desk.order.pictures.count) { f in Task { ask(await desk.add(pictures: f)) } }
            Hairline()
            Tray(icon: .overlay, title: "คลิปฟุตเทจรอง (B-roll / ซ้อนจอ)", sub: "คลิปสาธิตหรือคลิปสินค้า สูงสุด \(CutOrder.maxExtras) คลิป บอกช่วงเวลาและวิธีวางได้", info: extraInfo, items: desk.order.extras, max: CutOrder.maxExtras, note: { asking = .init(items: [$0], editing: true) }) {
                Button("ใส่คลิปรอง") { extras.photos = true }.buttonStyle(.lineSmall)
                Button("จากแอปไฟล์") { extras.files = true }.buttonStyle(.lineSmall)
            }
            .picksMedia($extras, kinds: [.video], limit: CutOrder.maxExtras - desk.order.extras.count) { f in ask(desk.add(extras: f)) }
        }
        .sheet(item: $asking) { PlacingNotes(items: $0.items, editing: $0.editing) }
        .sheet(isPresented: $making) { ImagePicker(room: CutOrder.maxPictures - desk.order.pictures.count) { f in making = false; Task { let new = await desk.add(pictures: f); try? await Task.sleep(for: .milliseconds(450)); ask(new) } } }
    }

    private func ask(_ new: [CutOrder.Extra]) { if !new.isEmpty { asking = .init(items: new, editing: false) } }

    private var pictureInfo: String {
        let c = AI.shared.status?.credits?.typical?.pictures, one = CutCost.extra(c, 1), all = Int(c?.max ?? 0)
        return "ให้ Edity อ่านและวางรูปให้ตรงจังหวะคำพูด ใช้เครดิตมากกว่าตัดคลิปอย่างเดียว" + (one > 0 && all > 0 ? " เพิ่มราว \(one) เครดิตเมื่อใส่ 1 รูป และราว \(CutCost.extra(c, all)) เครดิตเมื่อใส่ครบ \(all) รูป" : "") + "\n\nพิมพ์คำสั่งบอกช่วงเวลาที่จะวางแต่ละรูปได้ หรือสร้างภาพใหม่ด้วย AI ก่อนนำมาใส่"
    }
    private var extraInfo: String {
        let c = AI.shared.status?.credits?.typical?.overlays, one = CutCost.extra(c, 1), all = Int(c?.max ?? 0)
        return "การวิเคราะห์และวางคลิปฟุตเทจรองใช้เครดิตมากกว่าตัดคลิปหลักอย่างเดียว เพราะ AI ต้องดูเนื้อหาในคลิปรองเพื่อจับจังหวะให้ตรงคำพูด" + (one > 0 && all > 0 ? " เพิ่มราว \(one) เครดิตสำหรับ 1 คลิป และราว \(CutCost.extra(c, all)) เครดิตเมื่อใส่ครบ \(all) คลิป" : "") + "\n\nถ้าอยากประหยัดเครดิต ตัดคลิปหลักก่อนแล้วค่อยลากคลิปรองวางใน Editor เองได้ฟรี"
    }
}

private struct Tray<Buttons: View>: View {
    let icon: DuoIcon
    let title: String, sub: String, info: String
    let items: [CutOrder.Extra]
    let max: Int
    let note: (CutOrder.Extra) -> Void
    @ViewBuilder let buttons: Buttons
    @State private var told = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 14) {
                IconTile(icon)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                    Text(items.isEmpty ? sub : "แตะที่ไฟล์เพื่อบอกว่าอยากให้วางตรงไหน \(items.count) จาก \(max)").font(.app(.small)).foregroundStyle(.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button { told = true } label: { Image(systemName: "info.circle").font(.system(size: 18)).foregroundStyle(.muted).frame(width: 44, height: 44).contentShape(.rect) }
                    .buttonStyle(Press()).accessibilityLabel("เครดิตที่ใช้ของ\(title)")
                    .popover(isPresented: $told) { Text(info).font(.app(.small)).foregroundStyle(.ink).frame(width: 290, alignment: .leading).fixedSize(horizontal: false, vertical: true).padding(18).presentationCompactAdaptation(.popover) }
            }
            ForEach(items) { x in
                HStack(spacing: 0) {
                    Button { note(x) } label: {
                        HStack(spacing: 12) {
                            FileFrame(file: x.file).frame(width: 56, height: 56).clipShape(.rect(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(x.file.name).font(.app(.small, .medium)).foregroundStyle(.ink).lineLimit(1)
                                Text(x.note.isEmpty ? "บอกตำแหน่งที่จะวาง" : x.note).font(.app(.small)).foregroundStyle(x.note.isEmpty ? .skyDeep : .ink2).lineLimit(2)
                            }
                            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(Press())
                    Button { withAnimation(.move) { CutDesk.shared.remove(x) } } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("เอา \(x.file.name) ออก")
                }
                .padding(8).background(.n100, in: .rect(cornerRadius: 18, style: .continuous))
            }
            if items.count < max { Flow(spacing: 8) { buttons } }
        }
        .padding(.vertical, 12)
    }
}

/// Where each file should go, right after it was picked or from its row. Leaving it empty lets Edity choose.
struct PlacingNotes: View {
    let items: [CutOrder.Extra]
    let editing: Bool
    @State private var words: [String: String] = [:]
    @Environment(\.dismiss) private var dismiss

    private var video: Bool { items.first?.file.kind == .video }
    private var title: String {
        if editing { return video ? "คำสั่งการวางคลิปรอง" : "คำสั่งการวางรูปภาพ" }
        return items.count > 1 ? (video ? "บอกตำแหน่งวางคลิปรอง \(items.count) คลิป" : "บอกตำแหน่งวางรูปภาพ \(items.count) รูป") : video ? "บอกตำแหน่งวางคลิปรองนี้" : "บอกตำแหน่งวางรูปนี้"
    }
    private static let photo = [("รูปสินค้าใหญ่แล้วย่อเกาะมุม", "ขึ้นใหญ่กลางจอแล้วย่อเกาะมุมค้างไว้ตอนพูดถึงสินค้านี้"), ("ป๊อปกลางจอ", "วางป๊อปกลางจอชั่วครู่"), ("กรอบมุมจอ (PiP)", "วางกรอบมุมจอไม่บังหน้า"), ("ขึ้นเต็มจอชั่วครู่", "ขึ้นเต็มจอชั่วครู่ให้เห็นชัด")]
    private static let clip = [("ซ้อนในเฟรมเดียวกัน (PiP)", "วางซ้อนเป็นกรอบเล็กในเฟรมเดียวกัน"), ("สลับขึ้นเต็มจอ (B-roll)", "สลับขึ้นเต็มจอระหว่างเสียงพูดหลักเดินต่อ"), ("แบ่งครึ่งจอบน-ล่าง", "แบ่งครึ่งจอบน-ล่าง")]

    var body: some View {
        Panel(title, "ระบุช่วงเวลาหรือวิธีวางที่อยากได้ ไม่ใส่ก็ได้ กดเสร็จสิ้นหรือข้ามเพื่อให้ AI เลือกช่วงที่เข้ากับคำพูดให้เอง") {
            ForEach(items) { x in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        FileFrame(file: x.file).frame(width: 56, height: 56).clipShape(.rect(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(x.file.name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1)
                            Text(video ? "คลิปฟุตเทจรอง (B-roll / ซ้อนจอ)" : "รูปภาพประกอบคลิป").font(.app(.small)).foregroundStyle(.ink2)
                        }
                    }
                    TextInput("คำสั่งเพิ่มเติม ไม่บังคับ", text: text(x), prompt: video ? "เช่น แปะเป็นจอเล็กมุมขวาตอนพูดถึงเนื้อครีม หรือ สลับเต็มจอตอนพูดถึงการอาบน้ำ" : "เช่น เอารูปผู้ชายสะอาดนี้ใส่ตอนคลิปพูดถึงผู้ชายสะอาด", lines: 2...5, limit: CutOrder.noteLimit)
                    ChipWrap { ForEach(video ? Self.clip : Self.photo, id: \.0) { h in Chip(h.0, on: false) { add(h.1, to: x) } } }
                }
                if x.id != items.last?.id { Hairline() }
            }
            VStack(spacing: 10) {
                Button(editing ? "บันทึกคำสั่ง" : "เสร็จสิ้น") { CutDesk.shared.note(words.mapValues { $0.trimmingCharacters(in: .whitespacesAndNewlines) }); dismiss() }.buttonStyle(.inkLarge)
                Button(editing ? "ยกเลิก" : "ข้าม ให้ AI เลือกช่วงเอง") { dismiss() }.buttonStyle(.lineLarge)
            }
        }
        .onAppear { for x in items { words[x.id] = x.note } }
    }

    private func text(_ x: CutOrder.Extra) -> Binding<String> { Binding { words[x.id] ?? "" } set: { words[x.id] = $0 } }
    private func add(_ h: String, to x: CutOrder.Extra) {
        let now = (words[x.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !now.contains(h) { words[x.id] = now.isEmpty ? h : now + " " + h }
    }
}
