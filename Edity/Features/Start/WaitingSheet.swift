import SwiftUI

/// Behind the bell: everything that waits for this person, from both sides of Edity.
struct WaitingSheet: View {
    @State private var waiting = Waiting.shared
    private struct Line: Identifiable { let id: String; let icon: DuoIcon; let title: String; let text: String; let place: Place; let route: Route? }

    private var lines: [Line] {
        var l: [Line] = []
        // the notice itself stands on top of both workspaces: go to the one this person works in
        if waiting.notices > 0 { l.append(.init(id: "notices", icon: .shield, title: "ข่าวจากทีม Edity \(waiting.notices) เรื่อง", text: "ทีมงานจัดการเนื้อหาที่คุณลงไว้", place: .me, route: waiting.employerOrders + waiting.employerOffers > 0 && waiting.hub + waiting.invites + waiting.inquiries == 0 ? .employer : nil)) }
        if waiting.hub > 0 { l.append(.init(id: "hub", icon: .briefcase, title: "งานที่รอคุณทำต่อ \(waiting.hub) งาน", text: "ส่งร่าง แก้ตามที่ขอ หรือลงโพสต์", place: .chats, route: nil)) }
        if waiting.employerOrders > 0 { l.append(.init(id: "orders", icon: .receipt, title: "ออเดอร์ที่รอคุณ \(waiting.employerOrders) รายการ", text: "จ่ายเงิน ตรวจร่าง หรือยืนยันโพสต์", place: .chats, route: nil)) }
        if waiting.employerOffers > 0 { l.append(.init(id: "offers", icon: .megaphone, title: "มีคนเสนองานใหม่ \(waiting.employerOffers) คน", text: "ดูข้อเสนอในประกาศของคุณ", place: .me, route: .employerJobs)) }
        if waiting.invites > 0 { l.append(.init(id: "invites", icon: .deal, title: "แบรนด์ชวนร่วมงาน \(waiting.invites) คำเชิญ", text: "ตอบรับหรือปฏิเสธ", place: .me, route: .deals)) }
        if waiting.inquiries > 0 { l.append(.init(id: "inquiries", icon: .send, title: "มีคนติดต่อผ่านมีเดียคิท \(waiting.inquiries) ราย", text: "ยังไม่ได้ตอบ", place: .me, route: .kitBrands)) }
        return l
    }

    var body: some View {
        Panel("รอคุณอยู่", refresh: { await waiting.load(force: true) }) {
            if lines.isEmpty { Text("ตอนนี้ไม่มีอะไรรอ เมื่อมีงานส่งมา มีคนเสนองาน หรือถึงตาคุณในออเดอร์ จะขึ้นที่นี่").font(.app(.body)).foregroundStyle(.ink2).padding(.bottom, 12) }
            else { Rows(lines) { l in Row(l.icon, l.title, sub: l.text) { Router.shared.sheet = nil; if l.route == nil { Router.shared.paths[l.place] = [] }; Router.shared.go(to: l.place, l.route) } } }
        }
        .task { await waiting.load(force: true) }
    }
}
