import SwiftUI

/// The last tab: who I am, my money and credits, what waits for me, and the tools of both sides of the market.
struct MeScreen: View {
    @State private var session = Session.shared
    @State private var router = Router.shared
    @State private var desk = MeDesk()

    private var reading: Bool { if case .waiting = desk.facts.phase { true } else { false } }
    private var here: Bool { router.place == .me && router.atRoot }

    var body: some View {
        TabScreen("ฉัน", spacing: 18, refresh: session.signedIn ? { await load() } : nil) {
            if let u = session.user { person(u) } else if session.ready { MeGuest() } else { Card { RowSkeleton(rows: 3) } }
        } trailing: {
            RoundButton("gearshape", "ตั้งค่าบัญชี") { router.go(.settings) }
        }
        .task(id: "\(session.user?.id ?? "") \(here)") { if here, session.signedIn { await load() } }
        .onChange(of: session.user?.id) { desk.reset() }
        .onPaid(.proPlan) { await load() }
    }

    private func load() async {
        async let a: Void = desk.facts.load(), b: Void = Waiting.shared.load(force: true), c: Void = session.refresh()
        _ = await (a, b, c)
    }

    @ViewBuilder private func person(_ u: User) -> some View {
        let f = desk.facts.value
        MeHead(user: u, creator: session.creator)
        Notices()
        MeMoney(user: u, sums: desk.sums, reading: reading, earns: session.creator != nil)
        if let f {
            // someone who only hires is not pushed to sign up as a creator first
            let hires = f.isEmployer == true && session.creator == nil
            if !hires { first }
            if !desk.waiting.isEmpty || f.hub.profile.status == "published" { waiting }
            if hires { hiring(f); first }
            if session.creator != nil || !desk.upcoming.isEmpty { ComingUp(items: desk.upcoming) }
            creating
            if !hires { hiring(f) }
        } else if case .failed(let text) = desk.facts.phase { Trouble(text: text) { Task { await load() } } } else { Card { RowSkeleton(rows: 4) }.accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") }
        Card(padding: 0) {
            VStack(spacing: 0) {
                Row(.gear, "ตั้งค่าบัญชี", action: { router.go(.settings) })
                Hairline()
                Row(.help, "ช่วยเหลือและติดต่อ", action: { router.go(.support) })
            }
            .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
        }
    }

    @ViewBuilder private var first: some View { if let step = desk.step { StepCard(step: step) } else if let c = session.creator { OpenForWork(creator: c) } }

    private var waiting: some View {
        Card {
            CardHead("รอคุณอยู่")
            if desk.waiting.isEmpty { Text("ไม่มีอะไรค้าง ลองดูงานจากแบรนด์ หรือวางแผนคลิปถัดไปในแพลนเนอร์").font(.app(.body)).foregroundStyle(.ink2) }
            Rows(desk.waiting) { l in
                Row(l.icon, l.id, action: l.open) { if l.presses { Count(l.n) } else { Tag("\(l.n)") } }.accessibilityValue("\(l.n) รายการ")
            }
            .padding(.vertical, -6)
        }
    }

    private var creating: some View { group("เครื่องมือครีเอเตอร์") { ToolGrid(tools: Tool.creating) } }

    @ViewBuilder private func hiring(_ f: MeDesk.Facts) -> some View {
        if f.isEmployer == false {
            Card {
                CardHead("อยากจ้างครีเอเตอร์", sub: "ลงประกาศงาน ให้ AI ช่วยหาคน หรือจ้างหลายคนในแคมเปญเดียว เริ่มจากบอกว่าใครเป็นคนจ้าง")
                Button("เริ่มใช้พื้นที่นายจ้าง") { router.go(.employer) }.buttonStyle(.line)
            }
        } else { group("เครื่องมือนายจ้าง", more: "หน้าหลัก") { ToolGrid(tools: Tool.hiring) } }
    }

    private func group(_ title: String, more: String? = nil, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let more { CardHead(title, more: more) { router.go(.employer) } } else { CardHead(title) }
            content()
        }
    }
}

extension Tool {
    @MainActor private static func to(_ title: String, _ icon: DuoIcon, _ route: Route) -> Tool { Tool(title, icon) { Router.shared.go(route) } }

    /// Creator Hub, in the order of the website's menu
    @MainActor static let creating = [
        to("แพลนเนอร์", .calendar, .planner), to("งานที่ส่งมา", .deal, .deals), to("คลังวิดีโอ", .folder, .videos), to("ผลงาน", .star, .portfolio), to("สถิติช่อง", .stats, .channel),
        to("โปรไฟล์", .user, .hubProfile), to("บริการ", .store, .services), to("มีเดียคิท", .card, .kitSettings), to("การเงิน", .coin, .finance),
        to("ลิงก์ตรวจคลิป", .chatCheck, .videoLinks), to("แพ็กเกจ", .crown, .hubPlan),
    ]
    @MainActor static let hiring = [
        to("หาครีเอเตอร์", .search, .employerFind), to("ประกาศงาน", .megaphone, .employerJobs), to("แคมเปญ", .target, .campaigns), to("ออเดอร์", .receipt, .employerOrders),
        to("แพ็กคลิป", .layers, .packs), to("ที่เก็บไว้", .star, .employerSaved), to("ข้อมูลร้าน", .store, .employerProfile), to("แพ็กเกจ", .crown, .employerPlan),
    ]
}

/// what an account gives, for someone without one
private struct MeGuest: View {
    var body: some View {
        Card(.sky) {
            Text("ที่ทำงานของคุณบน Edity").font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            Text("ตัดคลิปเสร็จแล้ว ส่งให้แบรนด์ตรวจ เก็บเงิน และหางานถัดไปได้จากที่นี่ เริ่มใช้ฟรี").font(.app(.body)).foregroundStyle(.n700)
            Button("เข้าสู่ระบบหรือสมัคร") { Router.shared.signIn() }.buttonStyle(.inkLarge).padding(.top, 6)
        }
        Card { CardHead("สำหรับครีเอเตอร์", more: "วิธีใช้และราคา") { Router.shared.go(.forCreators) }; HubGives() }
        Card(padding: 0) {
            Row(.store, "สำหรับแบรนด์และนายจ้าง", sub: "หาครีเอเตอร์ ลงประกาศงาน และจ่ายผ่าน Safe Pay", action: { Router.shared.go(.forBrands) }).padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
        }
    }
}
