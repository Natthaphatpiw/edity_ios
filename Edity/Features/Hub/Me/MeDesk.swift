import Observation
import SwiftUI

/// What the "ฉัน" tab knows about this person on both sides of the market. A part that could not be read leaves the others standing.
@MainActor @Observable
final class MeDesk {
    /// `isEmployer` is nil when that could not be read
    struct Facts { var hub: HubOverview; var isEmployer: Bool?; var hiring: EmployerOverview? }
    let facts: Loader<Facts>

    init() {
        facts = Loader {
            async let mine: MyEmployer? = try? API.get("/v1/employer/profile")
            async let hiring: EmployerOverview? = try? API.get("/v1/employer/overview")
            async let planner: Void = PlannerStore.shared.load()
            let hub: HubOverview = try await API.get("/v1/hub/overview")
            await planner
            return await Facts(hub: hub, isEmployer: mine.map { $0.employer != nil }, hiring: hiring)
        }
    }

    /// forget the last account: the planner's store is shared and outlives a sign-out
    func reset() { facts.reset(); PlannerStore.shared.claim() }

    /// only once this account was read, so another one's money never shows
    var sums: PlannerSums? { facts.value == nil ? nil : PlannerStore.shared.loader.value.map { PlannerSums($0, month: Day.month(Day.today)) } }

    struct Line: Identifiable { let id: String; let icon: DuoIcon; let n: Int; var presses = true; let open: @MainActor () -> Void }

    /// What is waiting on this person, most pressing first; lines with nothing in them are left out.
    /// `presses`: they have to do something about it, so its count is red.
    var waiting: [Line] {
        guard let f = facts.value else { return [] }
        func go(_ r: Route) -> @MainActor () -> Void { { Router.shared.go(r) } }
        let work: @MainActor () -> Void = { Router.shared.workSide = .take; Router.shared.go(to: .work) }
        let h = f.hub, e = f.hiring
        return [
            Line(id: "คำชวนร่วมแคมเปญรอคุณตอบ", icon: .megaphone, n: Int(h.invitesNew), open: go(.deals)),
            Line(id: "แบรนด์ทักมาจากมีเดียคิท", icon: .chat, n: Int(h.inquiriesNew), open: go(.kitBrands)),
            Line(id: "ออเดอร์รอคุณส่งงานหรือโพสต์", icon: .briefcase, n: Int(h.ordersToDo), open: go(.deals)),
            Line(id: "ออเดอร์ที่คุณจ้างรอคุณ", icon: .receipt, n: Int(e?.ordersToDo ?? 0), open: go(.employerOrders)),
            Line(id: "ข้อเสนอใหม่ในประกาศงานของคุณ", icon: .post, n: Int(e?.proposalsNew ?? 0), open: go(.employerJobs)),
            Line(id: "รายการในแพลนเนอร์เลยกำหนด", icon: .calendar, n: sums?.late.count ?? 0, open: go(.planner)),
            Line(id: "งานที่โพสต์แล้วเกิน 15 วัน ยังไม่ได้รับเงิน", icon: .coin, n: Int(h.overduePayments), open: go(.finance)),
            Line(id: "ประกาศงานเปิดรับในหมวดของคุณ", icon: .search, n: Int(h.jobsForMe), presses: false, open: work),
            Line(id: "ข้อเสนอที่ยื่นไป รอนายจ้างตอบ", icon: .clock, n: Int(h.proposalsWaiting), presses: false, open: work),
        ].filter { $0.n > 0 }
    }

    /// the next days in the planner
    var upcoming: [PlannerItem] {
        let today = Day.today
        return PlannerStore.shared.items.filter { ($0.day ?? "") >= today && $0.status != .posted }.sorted { ($0.day ?? "", $0.time ?? "99") < ($1.day ?? "", $1.time ?? "99") }.prefix(5).map { $0 }
    }

    struct Step { let title: String; let text: String; let button: String; let route: Route; var missing: [String]? }
    /// the one thing a creator does next, from where they stand
    var step: Step? {
        guard let h = facts.value?.hub else { return nil }
        let p = h.profile, s = h.services, fresh = p.missing.count == 4
        if p.status != "published" {
            return Step(title: p.status == "none" || fresh ? "ลงทะเบียนครีเอเตอร์" : "กรอกโปรไฟล์ให้ครบ แล้วเปิดให้นายจ้างเห็น", text: "โปรไฟล์คือสิ่งที่นายจ้างใช้ตัดสินใจ กรอกครั้งเดียว ใช้ได้ทั้งตอนขายบริการและตอนยื่นข้อเสนองาน",
                        button: fresh ? "เริ่มลงทะเบียน" : "กรอกต่อ", route: .hubProfile, missing: fresh ? nil : p.missing)
        }
        guard s.published == 0 else { return nil }
        return Step(title: s.draft > 0 ? "บริการของคุณยังเป็นฉบับร่าง" : "ลงบริการแรกของคุณ", text: "ตั้งแพ็กเกจและราคา นายจ้างที่เจอโปรไฟล์จะสั่งงานได้เลย ไม่ต้องคุยราคากันใหม่ทุกครั้ง",
                    button: s.draft > 0 ? "ไปเปิดขาย" : "ลงบริการ", route: s.draft > 0 ? .services : .serviceEdit(nil))
    }
}
