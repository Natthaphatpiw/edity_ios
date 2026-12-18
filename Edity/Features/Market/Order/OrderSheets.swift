import SwiftUI

/// Everything that opens over the order room. A step that cannot be taken back says what it does before it does it.
struct OrderSheetView: View {
    let desk: OrderDesk
    let sheet: OrderSheet

    var body: some View {
        if let d = desk.d {
            switch sheet {
            case .approve: approve(d)
            case .release: AskPanel(title: "ยืนยันโพสต์และปล่อยเงิน", text: "ปล่อยเงินแล้วเรียกคืนไม่ได้ ถ้าโพสต์ยังไม่ตรงกับร่างที่อนุมัติ \(d.order.closed ? "" : "คุยในแชตหรือ")แจ้งปัญหาก่อน", yes: "ปล่อยเงิน", no: "ยังก่อน") { try await desk.act(.confirmPost) }
            case .cancel: AskPanel(title: "ยกเลิกออเดอร์นี้", text: "ยังไม่มีการชำระเงิน ยกเลิกแล้วเปิดกลับมาไม่ได้ ถ้าเปลี่ยนใจต้องสร้างออเดอร์ใหม่", yes: Labels.actionLabel[OrderAction.cancel], no: "ยังก่อน", hold: "กดค้างเพื่อยกเลิกออเดอร์") { try await desk.act(.cancel) }
            case .revise: ReviseSheet(desk: desk, d: d)
            case .tracking: TrackingSheet(desk: desk, o: d.order)
            case .draft: DraftSheet(desk: desk, d: d)
            case .post: PostSheet(desk: desk, d: d)
            case .spark: SparkSheet(desk: desk, o: d.order)
            case .handoff: HandoffSheet(desk: desk, id: d.order.id)
            case .rate: RateSheet(desk: desk, name: d.order.creatorName)
            case .dispute: DisputeSheet(desk: desk, demo: d.actingAsDemoCreator)
            }
        }
    }

    private func approve(_ d: OrderRoom) -> some View {
        AskPanel(title: "อนุมัติร่างนี้", text: d.order.needsPost == false ? "อนุมัติแล้วงานจบทันที เงินจะถูกปล่อยให้ครีเอเตอร์ และขอแก้เพิ่มไม่ได้" : "อนุมัติแล้วขอแก้เพิ่มไม่ได้ ครีเอเตอร์จะลงโพสต์จริงแล้วส่งลิงก์มาให้ยืนยัน", yes: Labels.actionLabel[OrderAction.approveDraft], no: "ยังก่อน") { try await desk.act(.approveDraft) }
    }
}

// MARK: the brand's side

private struct ReviseSheet: View {
    let desk: OrderDesk
    let d: OrderRoom
    @State private var note = ""
    /// ready-made requests: polite, and specific enough to act on
    private static let quick = [("เปิดคลิปให้ไวขึ้น", "รบกวนปรับช่วง 3 วินาทีแรกให้เข้าเรื่องเร็วขึ้น"), ("เห็นสินค้าชัดขึ้น", "รบกวนเพิ่มช็อตที่เห็นสินค้าและฉลากชัด ๆ"), ("แก้คำพูดหรือซับ", "รบกวนแก้คำพูดหรือซับช่วงนี้ให้ตรงกับข้อมูลสินค้า"),
                                ("เสียงเบาไป", "รบกวนเพิ่มเสียงพูดให้ดังกว่าเพลง"), ("กระชับขึ้น", "รบกวนตัดช่วงที่ซ้ำออกให้คลิปกระชับขึ้น"), ("ชวนซื้อชัดขึ้น", "รบกวนเพิ่มประโยคชวนกดตะกร้าหรือทักร้านตอนท้าย")]

    var body: some View {
        Panel("ขอแก้ร่าง", "ครั้งนี้นับเป็น 1 จากที่เหลือ \(Int(max(0, d.order.revisionsAllowed - d.order.revisionsUsed))) ครั้ง รวมทุกจุดไว้ในครั้งเดียวจะคุ้มที่สุด") {
            if let x = d.order.draft, x.reviewToken != nil { Button("ปักความเห็นบนคลิปแทน") { desk.leave { desk.show(x) } }.buttonStyle(.line) }
            ChipWrap { ForEach(Self.quick, id: \.0) { label, line in Chip(label, on: note.contains(line)) { add(line) } } }
            TextInput("อยากให้แก้อะไร", text: $note, help: "บอกนาทีของคลิปด้วยจะแก้ตรงจุดกว่า เช่น 0:12 ราคาผิด", lines: 4...10, limit: 1000)
            ActionButton("ส่งให้ครีเอเตอร์", busy: "กำลังส่ง") { try await desk.act(.requestRevision, ["note": .string(note.trimmed)]) }.disabled(note.trimmed.count < 5)
        }
    }
    private func add(_ line: String) {
        if note.contains(line) { note = note.replacing(line, with: "").replacing("\n\n", with: "\n").trimmed } else { note = String(((note.trimmed.isEmpty ? "" : note.trimmed + "\n") + line).prefix(1000)) }
    }
}

private struct TrackingSheet: View {
    let desk: OrderDesk
    @State private var carrier: String
    @State private var no: String
    private static let carriers = ["ไปรษณีย์ไทย", "Flash Express", "J&T Express", "KEX Express", "SPX Express", "DHL eCommerce", "NIM Express"]
    init(desk: OrderDesk, o: Order) { self.desk = desk; _carrier = State(initialValue: o.carrier ?? ""); _no = State(initialValue: o.trackingNo ?? "") }
    var body: some View {
        Panel("เลขพัสดุ", "ครีเอเตอร์จะเห็นทันทีในหน้านี้ และกดยืนยันเมื่อของถึง") {
            TextInput("เลขพัสดุ", text: $no, limit: 60).textInputAutocapitalization(.characters).autocorrectionDisabled()
            TextInput("ขนส่ง (ไม่บังคับ)", text: $carrier, prompt: "เช่น ไปรษณีย์ไทย", limit: 40)
            ChipWrap { ForEach(Self.carriers, id: \.self) { c in Chip(c, on: carrier == c) { carrier = carrier == c ? "" : c } } }
            ActionButton(Labels.actionLabel[OrderAction.setTracking], busy: "กำลังบันทึก") { try await desk.act(.setTracking, ["trackingNo": .string(no.trimmed), "carrier": .string(carrier.trimmed)]) }.disabled(no.trimmed.isEmpty)
        }
    }
}

private struct RateSheet: View {
    let desk: OrderDesk
    let name: String
    /// no stars are filled in for the buyer: a score they did not choose is not a review
    @State private var scores: [String: Int] = [:]
    @State private var text = ""
    private static let keys = [("response", "ตอบไว"), ("service", "บริการ"), ("skill", "ฝีมือ"), ("value", "คุ้มราคา")]
    var body: some View {
        Panel("ให้คะแนน \(name)") {
            VStack(spacing: 0) {
                ForEach(Self.keys, id: \.0) { key, label in
                    HStack(spacing: 0) {
                        Text(label).font(.app(.body)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(1..<6, id: \.self) { n in
                            Button { Haptic.pick(); scores[key] = n } label: { Image(systemName: n <= scores[key] ?? 0 ? "star.fill" : "star").font(.system(size: 22)).foregroundStyle(n <= scores[key] ?? 0 ? .star : .muted).frame(width: 44, height: 48).contentShape(.rect) }.buttonStyle(Press())
                        }
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel(label).accessibilityValue(scores[key].map { "\($0) ดาว" } ?? "ยังไม่ให้คะแนน")
                    .accessibilityAdjustableAction { d in scores[key] = min(5, max(1, (scores[key] ?? 0) + (d == .increment ? 1 : -1))) }
                }
            }
            TextInput("เล่าสั้น ๆ ว่าทำงานด้วยแล้วเป็นยังไง", text: $text, help: "แบรนด์อื่นจะเห็นในหน้าโปรไฟล์ของครีเอเตอร์", lines: 3...8, limit: 600)
            ActionButton("ส่งรีวิว", busy: "กำลังส่ง") { try await desk.rate(["scores": .object(scores.mapValues { .number(Double($0)) }), "text": .string(text.trimmed)]); Toast.show("ส่งรีวิวแล้ว") }.disabled(scores.count < Self.keys.count || text.trimmed.count < 5)
        }
    }
}

private struct DisputeSheet: View {
    let desk: OrderDesk
    let demo: Bool
    @State private var note = ""
    var body: some View {
        Panel("แจ้งปัญหากับทีม Edity", demo ? "งานนี้เป็นงานซ้อมกับครีเอเตอร์ตัวอย่าง จะไม่มีทีมงานมาตัดสิน" : "เงินจะพักไว้จนกว่าจะตัดสิน และระบบจะหยุดอนุมัติอัตโนมัติ" + (desk.d?.order.tip(" ถ้ายังไม่ได้คุยกัน ลองทักในแชตก่อนมักจบเร็วกว่า") ?? "")) {
            TextInput("เกิดอะไรขึ้น", text: $note, help: "บอกว่าอะไรไม่ตรงกับข้อตกลง และอยากให้จบแบบไหน", lines: 4...10, limit: 1000)
            ActionButton(Labels.actionLabel[OrderAction.dispute], busy: "กำลังส่ง", style: .deleteLarge) { try await desk.act(.dispute, ["note": .string(note.trimmed)]) }.disabled(note.trimmed.count < 10)
        }
    }
}

// MARK: the creator's side

private struct PostSheet: View {
    let desk: OrderDesk
    let d: OrderRoom
    @State private var link = ""
    var body: some View {
        Panel("ส่งลิงก์โพสต์", "ลงตามร่างที่อนุมัติ แล้ววางลิงก์โพสต์ที่นี่" + ((d.order.sparkAdsDays ?? 0) > 0 ? " ขั้นต่อไปคือส่งรหัสโฆษณาให้แบรนด์" : "")) {
            LinkInput(title: "ลิงก์โพสต์", link: $link)
            ActionButton("ส่งลิงก์โพสต์", busy: "กำลังส่ง") { try await desk.act(.submitPost, ["link": .string(link.trimmed)]) }.disabled(!link.isSecureLink)
        }
    }
}

private struct SparkSheet: View {
    let desk: OrderDesk
    let o: Order
    @State private var code: String
    init(desk: OrderDesk, o: Order) { self.desk = desk; self.o = o; _code = State(initialValue: o.sparkCode ?? "") }
    var body: some View {
        Panel("รหัสโฆษณาจาก TikTok", adRights(o.sparkAdsDays)) {
            Steps(["เปิดคลิปที่โพสต์แล้วในแอป TikTok แล้วแตะจุดสามจุด", "เลือก “การตั้งค่าโฆษณา” (Ad settings) แล้วเปิด “อนุญาตให้ใช้เป็นโฆษณา” (Ad authorization)", "กด “สร้างรหัส” (Generate) เลือกเวลาที่ใกล้ \(Int(o.sparkAdsDays ?? 0)) วันตามที่ตกลงที่สุด", "คัดลอกรหัสมาวางที่นี่"])
            HStack(alignment: .bottom, spacing: 8) {
                TextInput("รหัสโฆษณา", text: $code, limit: 160).textInputAutocapitalization(.never).autocorrectionDisabled()
                PasteButton(payloadType: String.self) { s in if let t = s.first { code = String(t.trimmed.prefix(160)) } }.labelStyle(.iconOnly).buttonBorderShape(.capsule).tint(.ink).frame(height: 52)
            }
            ActionButton(o.missesSpark ? Labels.actionLabel[OrderAction.submitSparkCode] : "เปลี่ยนรหัส", busy: "กำลังส่ง") { try await desk.act(.submitSparkCode, ["sparkCode": .string(code.trimmed)]) }.disabled(code.trimmed.isEmpty || code.trimmed == o.sparkCode)
        }
    }
}

/// an address with a paste button; says so when it is not a web address
struct LinkInput: View {
    let title: String
    @Binding var link: String
    var help: String?
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            TextInput(title, text: $link, prompt: "https://", help: help, error: !link.trimmed.isEmpty && !link.isSecureLink ? "ลิงก์ต้องขึ้นต้นด้วย https://" : nil, limit: 400).keyboardType(.URL).textContentType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
            PasteButton(payloadType: URL.self) { u in if let u = u.first { link = u.absoluteString } }.labelStyle(.iconOnly).buttonBorderShape(.capsule).tint(.ink).frame(height: 52).padding(.top, 26)
        }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isSecureLink: Bool { trimmed.wholeMatch(of: /(?i)https:\/\/\S+\.\S+/) != nil }
}
