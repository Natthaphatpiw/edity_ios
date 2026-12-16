import SwiftUI
import UniformTypeIdentifiers

/// One job's money: has it come in, was tax taken off, and the 50 ทวิ that proves it.
struct JobMoneySheet: View {
    let item: PlannerItem
    let isPro: Bool
    let saved: () async -> Void
    let toPro: () -> Void

    @State private var pay: PayStatus
    @State private var day: String?
    @State private var rate: Double
    @State private var year: Int
    @State private var doc: URL?
    @State private var picking = false
    @State private var fromPhotos = false
    @State private var asking = false
    @State private var filing = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    init(item: PlannerItem, isPro: Bool, paid: Bool = false, saved: @escaping () async -> Void, toPro: @escaping () -> Void) {
        self.item = item; self.isPro = isPro; self.saved = saved; self.toPro = toPro
        _pay = State(initialValue: paid ? .paid : item.pay)
        _day = State(initialValue: (item.paidAt ?? "").isEmpty ? Books.day(.now) : Books.day(item.paidAt))
        _rate = State(initialValue: item.whtPct ?? 0)
        _year = State(initialValue: Int(item.taxYear ?? 0))
        _doc = State(initialValue: item.taxDoc)
    }

    private var wht: Double { Books.withheld(item.amount, rate) }
    private var auto: Int { Books.year(pay == .paid ? day ?? Books.day(.now) : item.moneyDay) }
    private var years: [(Int, String)] {
        let near = [auto + 1, auto, auto - 1, auto - 2]
        return [(0, "ตามวันที่ได้รับเงิน (\(Books.be(auto)))")] + (near + (year > 0 && !near.contains(year) ? [year] : [])).map { ($0, Books.be($0)) }
    }

    var body: some View {
        Screen(item.title, sub: (item.brand.isEmpty ? "" : item.brand + " ") + "ค่าจ้าง \(Fmt.baht(item.amount))", closes: true) {
            FormCard("เงินเข้าหรือยัง") {
                // a request from the media kit arrives with a budget but nothing agreed
                ChipWrap { ForEach([(PayStatus.none, "ยังไม่ตกลงกัน"), (.waiting, "รอโอน"), (.paid, "ได้รับแล้ว")], id: \.0) { o in Chip(o.1, on: pay == o.0) { withAnimation(.move) { pay = o.0 } } } }
                if pay == .paid { PaidDay(day: $day) }
            }
            FormCard("ลูกค้าหักภาษี ณ ที่จ่ายกี่เปอร์เซ็นต์", sub: "ดูจากยอดที่โอนมาจริงหรือใบ 50 ทวิ ลูกค้าบุคคลธรรมดามักไม่หัก") {
                ChipWrap { ForEach([0.0, 1, 2, 3, 5], id: \.self) { r in Chip(r == 0 ? "ไม่หัก" : pct(r), on: rate == r) { rate = r } } }
                if rate > 0 { VStack(spacing: 0) { Pair("ถูกหัก", Fmt.baht(wht)); Pair("รับสุทธิ", Fmt.baht(item.amount - wht), strong: true) }.plate(12) }
            }
            FormCard("ใบ 50 ทวิ", sub: "หนังสือรับรองที่ลูกค้าออกให้เมื่อหักภาษี ใช้ตอนยื่นภาษีเพื่อขอเครดิตหรือขอคืน") {
                Flow(spacing: 8) {
                    if let doc { Button("เปิดใบ 50 ทวิ") { openURL(doc) }.buttonStyle(.line) }
                    Button { if isPro { asking = true } else { toPro() } } label: { HStack(spacing: 8) { if filing { ProgressView() }; Text(filing ? "กำลังเก็บไฟล์" : doc == nil ? "แนบไฟล์" : "เปลี่ยนไฟล์") } }.buttonStyle(.line)
                    if doc != nil { ActionButton("เอาออก", style: .danger) { try await remove() } }
                }
                .disabled(filing)
                if !isPro, doc == nil { Text("การเก็บใบ 50 ทวิ เป็นส่วนหนึ่งของแพ็กเกจ Pro").font(.app(.small)).foregroundStyle(.ink2) }
            }
            FormCard("ปีภาษี") { MenuInput("นับเข้าปีภาษี", years, value: $year, help: "ปกติใช้ปีที่ได้รับเงิน เปลี่ยนเฉพาะเมื่อใบ 50 ทวิ ระบุปีอื่น") }
        } bottom: {
            ActionButton("บันทึก", busy: "กำลังบันทึก") { try await save() }.disabled(filing)
        }
        .interactiveDismissDisabled(filing)
        .confirmationDialog("แนบใบ 50 ทวิ", isPresented: $asking) {
            Button("เลือกจากรูปถ่าย") { fromPhotos = true }
            Button("เลือกไฟล์") { picking = true }
            Button("ยกเลิก", role: .cancel) {}
        }
        .mediaPicker($fromPhotos, kinds: [.image]) { files in if let f = files.first { file { try await Self.photo(f) } } }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.pdf, .jpeg, .png, .webP]) { r in if case .success(let u) = r { file { try await Self.document(u) } } }
    }

    private func patch(_ body: [String: JSONValue]) async throws { try await API.tell("PATCH", "/v1/hub/planner/items/\(item.id)", JSONValue.object(body)) }

    private func save() async throws {
        let paid = pay == .paid
        try await patch(["pay": .string(pay.rawValue), "paidAt": paid ? .string("\(day ?? Books.day(.now))T12:00:00+07:00") : .null, "whtPct": rate > 0 ? .number(rate) : .null, "taxYear": year > 0 ? .number(Double(year)) : .null])
        Haptic.done()
        await saved()
        dismiss()
    }

    private func remove() async throws { try await patch(["taxDocUrl": .null]); doc = nil; await saved() }

    private func file(_ send: @escaping () async throws -> String) {
        filing = true
        Task {
            defer { filing = false }
            do {
                let address = try await send()
                try await patch(["taxDocUrl": .string(address)])
                doc = URL(string: address)
                Toast.show("เก็บใบ 50 ทวิไว้กับงานนี้แล้ว")
                await saved()
            } catch where error.api?.needsPlan == true { toPro() } catch { Problem.show(error) }
        }
    }

    private static let most = 10 << 20
    private static let tooBig = APIError(status: 400, message: "ไฟล์ต้องไม่เกิน 10 MB")

    /// a photo of the paper, as a JPEG the folder takes
    private static func photo(_ f: MediaFile) async throws -> String {
        defer { try? FileManager.default.removeItem(at: f.url) }
        guard let d = await f.frame(at: 0, side: 2400)?.jpegData(compressionQuality: 0.86) else { throw APIError(status: 400, message: "เปิดรูปนี้ไม่ได้ ลองไฟล์อื่น") }
        guard d.count <= most else { throw tooBig }
        return try await Upload.data(d, as: .doc, name: (f.name as NSString).deletingPathExtension + ".jpg", type: "image/jpeg").url
    }

    private static func document(_ u: URL) async throws -> String {
        let open = u.startAccessingSecurityScopedResource()
        defer { if open { u.stopAccessingSecurityScopedResource() } }
        let d = try Data(contentsOf: u)
        guard d.count <= most else { throw tooBig }
        return try await Upload.data(d, as: .doc, name: u.lastPathComponent, type: Upload.mime(u)).url
    }
}

/// the day money came in: never after today
private struct PaidDay: View {
    @Binding var day: String?
    var body: some View {
        Field("วันที่ได้รับเงิน", help: "รายได้นับเข้าปีของวันที่ได้รับเงิน") {
            DatePicker("วันที่ได้รับเงิน", selection: Binding { Fmt.date(day) ?? .now } set: { day = Fmt.day($0) }, in: ...Date.now, displayedComponents: .date)
                .labelsHidden().tint(.ink).environment(\.locale, Locale(identifier: "th_TH")).environment(\.calendar, Calendar(identifier: .buddhist)).frame(minHeight: Metrics.touch)
        }
    }
}
