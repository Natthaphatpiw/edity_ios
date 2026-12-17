import SwiftUI

/// A job post as a structured brief. What is typed here is what the creator's checklist, the brand's own review
/// and the AI that cuts the clip read later. The server has no change of a posted job: an old post fills in a new one.
struct JobFormScreen: View {
    let job: JobPost?
    @State private var d: JobDraft
    @State private var session = Session.shared
    @State private var leaving = false
    private let start: JobDraft.Form

    init(job: JobPost?) { self.job = job; let d = JobDraft(from: job); start = d.f; _d = State(initialValue: d) }

    var body: some View {
        ScrollViewReader { page in
            Screen("ลงประกาศงาน") {
                if session.ready, !session.signedIn { EmptyNote(.megaphone, "เข้าสู่ระบบก่อน แล้วกลับมาลงประกาศได้เลย", button: "เข้าสู่ระบบ") { Router.shared.signIn() } } else { form }
            } bottom: {
                if session.signedIn {
                    if d.most > 0 { HStack { Text("จ่ายสูงสุดรวม").foregroundStyle(.ink2); Spacer(); Text(Fmt.baht(d.most)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink) }.font(.app(.label)).padding(.horizontal, 6) }
                    ActionButton("ลงประกาศ", busy: "กำลังลงประกาศ") {
                        if let wrong = d.check() {
                            Toast.show("ยังลงประกาศไม่ได้ แก้ช่องที่มีข้อความสีแดงก่อน", .bad)
                            withAnimation(.move) { page.scrollTo(wrong, anchor: .center) }
                            return
                        }
                        let made = try await d.post()
                        Toast.show("ลงประกาศแล้ว")
                        Router.shared.back()
                        Router.shared.go(.job(made.id))
                    }
                }
            }
        }
        .task(id: session.user?.id) { if session.signedIn { await d.load() } }
    }

    @ViewBuilder private var form: some View {
        Text(job == nil ? "เล่างานครั้งเดียว ครีเอเตอร์ที่สนใจจะยื่นข้อเสนอพร้อมราคาเข้ามา ลงประกาศไม่มีค่าใช้จ่าย" : "ใส่ข้อมูลจากประกาศเดิมไว้ให้แล้ว เมื่อกดลงประกาศจะเป็นประกาศใหม่ ประกาศเดิมไม่เปลี่ยน").font(.app(.body)).foregroundStyle(.n700).padding(.horizontal, 2)
        JobGoalPart(d: d)
        JobProductPart(d: d)
        JobWordsPart(d: d)
        JobRulesPart(d: d)
        JobRightsPart(d: d)
        JobBudgetPart(d: d)
        JobSummaryCard(d: d)
    }
}

private struct JobSummaryCard: View {
    let d: JobDraft
    var body: some View {
        let f = d.f
        Card(.sky, spacing: 4) {
            Text(f.title.trimmingCharacters(in: .whitespaces).isEmpty ? "ประกาศของคุณ" : f.title).font(.app(.heading, .semibold)).foregroundStyle(f.title.isEmpty ? .ink2 : .ink).lineLimit(3).padding(.bottom, 6)
            Pair("งานแบบ", Labels.jobGoal[f.goal])
            Pair("งบต่อคน", f.top <= 0 ? "ยังไม่ได้ใส่" : f.budgetMin > 0 && f.budgetMin < f.top ? Fmt.baht(f.budgetMin, f.top) : Fmt.baht(f.top))
            Pair("รับกี่คน", "\(Int(f.people)) คน")
            if f.due != nil { Pair("ส่งงานภายใน", Fmt.thai(f.due)) }
            if d.most > 0 { Pair("จ่ายสูงสุดรวม", Fmt.baht(d.most), strong: true) }
            Text("ลงประกาศฟรี มีค่าบริการ \(pct(d.fee)) ตอนคุณรับข้อเสนอและชำระเงินเท่านั้น").font(.app(.small)).foregroundStyle(.n700).padding(.top, 6)
        }
    }
}
