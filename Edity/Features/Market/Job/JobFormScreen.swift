import SwiftUI

/// A job, written the way people write a post: the words and the pictures first, then what it pays and the rest as chips that
/// open one at a time, and what most posts leave as it is folded away. The same card as in the feed shows how it will look.
/// What is typed here is also what the creator's checklist, the brand's own review and the AI that cuts the clip read later.
/// The server has no change of a posted job: an old post fills in a new one.
struct JobFormScreen: View {
    let job: JobPost?
    @State private var d: JobDraft
    @State private var session = Session.shared
    @State private var part: JobPart? = .product
    @State private var more = false
    @State private var sent = false
    private let start: JobDraft.Form, pictures: [String]

    init(job: JobPost?) { self.job = job; let d = JobDraft(from: job); start = d.f; pictures = d.pictures.map(\.id); _d = State(initialValue: d) }

    var body: some View {
        ScrollViewReader { page in
            Screen("ลงประกาศงาน") {
                if session.ready, !session.signedIn { EmptyNote(.megaphone, "เข้าสู่ระบบก่อน แล้วกลับมาลงประกาศได้เลย", button: "เข้าสู่ระบบ") { Router.shared.signIn() } } else { form(page) }
            } bottom: {
                if session.signedIn {
                    if d.most > 0 { HStack { Text("จ่ายสูงสุดรวม").foregroundStyle(.ink2); Spacer(); Text(Fmt.baht(d.most)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink) }.font(.app(.label)).padding(.horizontal, 6) }
                    ActionButton("ลงประกาศ", busy: "กำลังลงประกาศ") {
                        if let wrong = d.check() {
                            Toast.show("ยังลงประกาศไม่ได้ แก้ช่องที่มีข้อความสีแดงก่อน", .bad)
                            show(wrong, page)
                            return
                        }
                        if let wait = d.waiting { Toast.show(wait, .bad); return }
                        let made = try await d.post()
                        sent = true
                        Toast.show("ลงประกาศแล้ว")
                        Router.shared.back()
                        Router.shared.go(.job(made.id))
                    }
                }
            }
        }
        .asksBeforeLeaving(!sent && (d.f != start || d.pictures.map(\.id) != pictures))
        .task(id: session.user?.id) { if session.signedIn { await d.load() } }
    }

    @ViewBuilder private func form(_ page: ScrollViewProxy) -> some View {
        Text(job == nil ? "เล่างานครั้งเดียว ครีเอเตอร์ที่สนใจจะยื่นข้อเสนอพร้อมราคาเข้ามา ลงประกาศไม่มีค่าใช้จ่าย" : "ใส่ข้อมูลจากประกาศเดิมไว้ให้แล้ว เมื่อกดลงประกาศจะเป็นประกาศใหม่ ประกาศเดิมไม่เปลี่ยน").font(.app(.body)).foregroundStyle(.n700).padding(.horizontal, 2)
        JobWordsPart(d: d) { show(.product, page) }
        JobFactsPart(d: d, part: $part)
        JobMorePart(d: d, open: $more)
        CardHead("โพสต์จะออกมาแบบนี้").padding(.horizontal, 4).padding(.top, 10)
        JobCard(job: d.preview, draft: d.pictures.map(\.photo))
        Text("ลงประกาศฟรี มีค่าบริการ \(pct(d.fee)) ตอนคุณรับข้อเสนอและชำระเงินเท่านั้น").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
    }

    /// opens what holds the field and brings it into view
    private func show(_ spot: JobDraft.Spot, _ page: ScrollViewProxy) {
        withAnimation(.move) {
            if let p = JobPart.holding(spot) ?? JobPart.allCases.first(where: { $0.spot.map { d.bad[$0] != nil } ?? false }) { part = p }
            if d.bad[.deliverables] != nil || d.bad[.referenceUrl] != nil { more = true }
        }
        Task {
            // it has to be there before it can be scrolled to
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.move) { page.scrollTo(spot, anchor: .center) }
        }
    }
}
