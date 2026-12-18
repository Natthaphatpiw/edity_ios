import SwiftUI

/// Making the link a client checks a draft with: a new one, the next round of an old one, or the draft of an order.
/// The copy they see gets its watermark here on the phone before anything is sent.
struct ReviewLinkForm: View {
    let video: CreatorVideo
    @State private var store = VideoStore.shared
    // both are chosen in a menu, so all of them are needed:
    // only jobs this account works on, at the step where a draft is expected, and links that can take another round
    @State private var orders = Loader<[Order]> { try await Pages<OrdersPage>("/v1/market/orders", ["side": "creator", "state": "drafting"]).all() }
    @State private var links = Loader<[ReviewLink]> { try await Pages<Paged<ReviewLink>>("/v1/reviews/mine", ["open": "1"]).all() }
    @State private var job = ClipJob()
    @State private var order: String
    @State private var replace: String
    @State private var title: String
    @State private var gate = LinkGate()
    @State private var note = ""
    @State private var protect = true
    @State private var made: ReviewLink?
    @Environment(\.dismiss) private var dismiss

    init(video: CreatorVideo, orderId: String? = nil, replace: String? = nil) {
        self.video = video
        _order = State(initialValue: orderId ?? ""); _replace = State(initialValue: replace ?? ""); _title = State(initialValue: video.title)
    }

    private var jobs: [Order] { orders.value ?? [] }
    private var open: [ReviewLink] { links.value ?? [] }
    private var orderReady: Bool { order.isEmpty || jobs.contains { $0.id == order } }

    var body: some View {
        ClipSheet(job) {
            Screen(made == nil ? (order.isEmpty ? "ส่งลิงก์ให้ลูกค้าตรวจ" : "ส่งร่างให้ผู้จ้างตรวจ") : "ส่งแล้ว", closes: true) {
                if let made { LinkReady(link: made) { leave { Router.shared.go(.review(token: made.token)) } } } else { form.disabled(job.busy) }
            } bottom: {
                if made == nil {
                    ClipJobNote(job: job) { dismiss() }
                    if !job.busy { Button(order.isEmpty ? (replace.isEmpty ? "สร้างลิงก์" : "อัปเดตลิงก์") : "ส่งร่างให้ตรวจ", action: make).buttonStyle(.inkLarge).disabled(!orderReady) }
                } else { Button("เสร็จแล้ว") { dismiss() }.buttonStyle(.inkLarge) }
            }
        }
        .task { async let a: Void = orders.load(); async let b: Void = links.load(); _ = await (a, b) }
        .onChange(of: order) { replace = "" }
    }

    @ViewBuilder private var form: some View {
        Card(spacing: 18) {
            HStack(spacing: 14) {
                ClipCover(video).frame(width: 54, height: 96).background(.ink).clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(video.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                    FactLine(video.variantLabel, Fmt.clock(video.duration))
                }
            }
            if !jobs.isEmpty || !order.isEmpty {
                MenuInput("ส่งให้งานไหน", [("", "ไม่ผูกกับออเดอร์ ส่งลิงก์เอง")] + jobs.map { ($0.id, "\($0.title) (\($0.buyerName))") } + (orderReady ? [] : [(order, orders.value == nil ? "กำลังโหลดงาน" : "งานนี้ยังไม่ถึงขั้นส่งร่าง")]), value: $order)
            }
            if !order.isEmpty {
                TextInput("ข้อความถึงผู้จ้าง", text: $note, prompt: "เช่น แก้ราคาและซับตามที่ขอแล้ว", lines: 3...8, limit: 1000)
            } else if !open.isEmpty || !replace.isEmpty {
                MenuInput("ลิงก์", [("", "สร้างลิงก์ใหม่")] + open.map { ($0.id, "อัปเดตลิงก์เดิม: \($0.title) (รอบที่ \(Int($0.round) + 1))") }, value: $replace)
            }
        }
        if order.isEmpty, replace.isEmpty {
            Card(spacing: 18) {
                TextInput("ชื่อที่ลูกค้าเห็น", text: $title, limit: 120)
                LinkGateFields(gate: $gate)
            }
        }
        Card { SwitchRow("ใส่ลายน้ำในคลิปที่ลูกค้าเห็น", sub: protect ? (order.isEmpty ? "ลูกค้าได้ไฟล์จริงเมื่อคุณกดปล่อยไฟล์ในห้องตรวจ แม้กดอนุมัติแล้วก็ตาม" : "แบรนด์ได้ไฟล์จริงเมื่อกดอนุมัติ") : "ลูกค้าจะเห็นคลิปจริงแบบไม่มีลายน้ำ และอาจบันทึกไปใช้ได้", on: $protect) }
    }

    private func make() {
        if order.isEmpty, replace.isEmpty, !gate.check(keeps: false) { return Haptic.failed() }
        job.run("กำลังเตรียมคลิป") { step in
            var body: [String: JSONValue] = ["videoId": .string(video.id)]
            if protect {
                // Pro leaves our name off everything a client sees
                let copy = try await ClipVersions.protected(video, mark: Session.shared.isPro ? "ตัวอย่างตรวจงาน" : "ตัวอย่างตรวจงาน Edity") { p, sending in step(sending ? "กำลังอัปโหลดตัวอย่าง" : "กำลังใส่ลายน้ำ", sending ? 0.7 + p * 0.28 : p * 0.7) }
                body["previewUrl"] = .string(copy)
            } else { body["unprotected"] = true }
            step("กำลังสร้างลิงก์", 0.99)
            let words = note.trimmingCharacters(in: .whitespacesAndNewlines)
            if !words.isEmpty { body["note"] = .string(words) }
            let a: Answer
            if !replace.isEmpty { a = try await API.send("POST", "/v1/reviews/\(replace)/version", JSONValue.object(body), timeout: 60) } else {
                let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
                body["title"] = .string(name.isEmpty ? video.title : name)
                if order.isEmpty { body.merge(gate.body) { $1 } } else { body["orderId"] = .string(order) }
                a = try await API.send("POST", "/v1/reviews", JSONValue.object(body), timeout: 60)
            }
            withAnimation(.move) { made = a.review }
            await store.loadLinks()
        }
    }
    private struct Answer: Decodable { let review: ReviewLink }

    private func leave(_ next: @escaping @MainActor () -> Void) { dismiss(); Task { try? await Task.sleep(for: .milliseconds(400)); next() } }
}

/// the finished link: copy it, share it, look at it as the client does
private struct LinkReady: View {
    let link: ReviewLink
    let look: () -> Void
    private var url: URL { siteLink("/review/\(link.token)") }
    var body: some View {
        Card(spacing: 14) {
            Text(link.orderId != nil ? "ส่งร่างให้ผู้จ้างแล้ว" : link.round > 1 ? "อัปเดตเป็นรอบที่ \(Int(link.round)) แล้ว ลิงก์เดิมใช้ได้เลย" : "ลิงก์พร้อมส่งแล้ว").font(.app(.heading, .semibold)).foregroundStyle(.ink)
            Text(url.absoluteString).font(.app(.small)).foregroundStyle(.ink).textSelection(.enabled).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.n100, in: .rect(cornerRadius: 16, style: .continuous))
            Flow(spacing: 8) {
                CopyButton("คัดลอกลิงก์", url.absoluteString)
                ShareLink(item: url) { Label("ส่งต่อ", systemImage: "square.and.arrow.up") }.buttonStyle(.line)
                Button("ดูแบบที่ลูกค้าเห็น", action: look).buttonStyle(.line)
            }
            Text(link.orderId != nil ? "ผู้จ้างเปิดดูและอนุมัติในห้องตรวจงานได้เลย พออนุมัติแล้วไฟล์จริงจะเปิดให้ดาวน์โหลดเอง เพราะเงินอยู่ใน Safe Pay แล้ว" : "ลูกค้าปักคอมเมนต์ตามวินาทีได้โดยไม่ต้องสมัคร ได้รับเงินแล้วค่อยกดปล่อยไฟล์จริงในห้องตรวจงาน")
                .font(.app(.small)).foregroundStyle(.ink2)
        }
    }
}

/// Who may open a link and for how long, as the form holds it.
struct LinkGate {
    var access = ReviewAccessMode.public
    var password = ""
    var emails = ""
    /// 0 never ends; nil leaves the end date as it is
    var days: Int? = 30
    /// the button was pressed once: what is missing is said
    var tried = false

    private var list: [String] { emails.split { $0.isWhitespace || ",;".contains($0) }.map(String.init) }

    /// `keeps`: the link has a password already, an empty field leaves it
    func passwordProblem(keeps: Bool) -> String? { let p = password.trimmingCharacters(in: .whitespaces); return p.count < 6 && !(keeps && p.isEmpty) ? "อย่างน้อย 6 ตัวอักษร" : nil }
    var emailsProblem: String? { list.isEmpty ? "ใส่อย่างน้อย 1 อีเมล" : list.first { !Check.email($0) }.map { "“\($0)” ยังไม่ใช่อีเมล" } }
    mutating func check(keeps: Bool) -> Bool {
        tried = true
        return access == .password ? passwordProblem(keeps: keeps) == nil : access == .emails ? emailsProblem == nil : true
    }
    var body: [String: JSONValue] {
        var b: [String: JSONValue] = ["accessMode": .string(access.rawValue)]
        if let days { b["expiresDays"] = .number(Double(days)) }
        let p = password.trimmingCharacters(in: .whitespaces)
        if access == .password, !p.isEmpty { b["password"] = .string(p) }
        if access == .emails { b["allowedEmails"] = .list(list.map { .string($0) }) }
        return b
    }
}

struct LinkGateFields: View {
    @Binding var gate: LinkGate
    /// the end date an existing link has
    var until: String?
    var keeps = false
    static let access: [(ReviewAccessMode, String)] = [(.public, "ทุกคนที่มีลิงก์"), (.password, "ต้องใส่รหัส"), (.emails, "เฉพาะอีเมลที่เลือก")]
    private let spans = [(7, "7 วัน"), (30, "30 วัน"), (90, "90 วัน"), (0, "ไม่หมดอายุ")]

    var body: some View {
        Field("ใครเปิดดูได้") { ChipWrap { ForEach(Self.access, id: \.0) { m, t in Chip(t, on: gate.access == m) { withAnimation(.move) { gate.access = m } } } } }
        if gate.access == .password {
            TextInput("รหัสผ่าน", text: $gate.password, prompt: keeps ? "เว้นว่างไว้ถ้าใช้รหัสเดิม" : "", help: "ส่งรหัสให้ลูกค้าแยกจากลิงก์", error: gate.tried ? gate.passwordProblem(keeps: keeps) : nil, limit: 64) { gate.passwordProblem(keeps: keeps) }.textInputAutocapitalization(.never).autocorrectionDisabled()
        }
        if gate.access == .emails {
            TextInput("อีเมลที่เปิดได้", text: $gate.emails, help: "คั่นด้วยเว้นวรรคหรือจุลภาค คนที่เปิดต้องเข้าสู่ระบบ Edity ด้วยอีเมลนี้", error: gate.tried ? gate.emailsProblem : nil, lines: 2...5) { gate.emailsProblem }.keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
        }
        Field("เปิดได้นานแค่ไหน", help: until.map { $0.isEmpty ? "ตอนนี้ไม่หมดอายุ" : "ตอนนี้เปิดได้ถึง \(Fmt.thai($0)) เลือกใหม่จะนับจากวันนี้" }) {
            ChipWrap { ForEach(spans, id: \.0) { d, t in Chip(t, on: gate.days == d) { gate.days = until != nil && gate.days == d ? nil : d } } }
        }
    }
}
