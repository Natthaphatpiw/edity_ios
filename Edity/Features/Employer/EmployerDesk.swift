import SwiftUI

/// Everything the employer's first screen reads. A part that could not be read leaves the others standing.
struct DeskData {
    var overview: EmployerOverview?
    var campaigns: [Campaign] = []
    /// nil when the list did not load: the overview's count still says that work is waiting
    var orders: [Order]?
    var trouble: String?

    static func fetch() async throws -> DeskData {
        async let camps: Paged<Campaign>? = try? API.get("/v1/employer/campaigns")
        async let orders: [Order]? = try? API.ordersIBuy()
        var d = DeskData()
        do { d.overview = try await API.get("/v1/employer/overview") } catch {
            guard let t = error.thai else { throw error }
            d.trouble = t
        }
        d.campaigns = await camps?.items.filter { $0.status != "completed" } ?? []
        d.orders = await orders
        return d
    }

    struct Line: Identifiable { let id: String; let icon: DuoIcon; let title: String; let text: String; let route: Route; var count = 0 }

    /// what the work is waiting on the employer for, most pressing first
    var waiting: [Line] {
        let shown = 4
        var l: [Line] = []
        if let orders {
            let mine = orders.filter { $0.employerNext.mine }
            l += mine.prefix(shown).map { o in
                let icon: DuoIcon = switch o.status { case .awaitingPayment: .wallet; case .draftSubmitted: .play; case .posted: .screen; default: .box }
                return Line(id: o.id, icon: icon, title: "\(o.title) กับ \(o.creatorName)", text: o.employerNext.text, route: .order(o.id))
            }
            if mine.count > shown { l.append(Line(id: "more", icon: .receipt, title: "ออเดอร์อื่นที่รอคุณ", text: "รอชำระ ตรวจร่าง หรือยืนยันโพสต์", route: .employerOrders, count: mine.count - shown)) }
        } else if let n = overview?.ordersToDo, n > 0 {
            l.append(Line(id: "orders", icon: .receipt, title: "ออเดอร์รอคุณ", text: "รอชำระ ตรวจร่าง หรือยืนยันโพสต์ งานจะเดินต่อเมื่อคุณตอบ", route: .employerOrders, count: Int(n)))
        }
        if let n = overview?.proposalsNew, n > 0 { l.append(Line(id: "offers", icon: .chat, title: "ข้อเสนอใหม่", text: "ครีเอเตอร์บอกราคาและวันส่งงานมาแล้ว เลือกคนที่ชอบได้เลย", route: .employerJobs, count: Int(n))) }
        l += campaigns.filter { ($0.memberCount ?? 0) > 0 && ($0.hiredCount ?? 0) == 0 }.map {
            Line(id: $0.id, icon: .users, title: "“\($0.title)” ยังไม่ได้จ้างใคร", text: "มีครีเอเตอร์ในรายชื่อ \(Int($0.memberCount ?? 0)) คน เปิดดูว่าใครพร้อมรับงานแล้ว", route: .campaign($0.id))
        }
        return l
    }
}

/// Every visit after the first: what waits, what is running, then the ways to find people.
struct EmployerDesk: View {
    let employer: EmployerProfile
    @State private var desk = Loader<DeskData> { try await DeskData.fetch() }
    private var router: Router { .shared }

    var body: some View {
        Screen(employer.name.isEmpty ? "สำหรับนายจ้าง" : employer.name, refresh: { await desk.load() }) {
            let d = desk.value, waiting = d?.waiting ?? []
            if let d {
                if let t = d.trouble { Card { Trouble(text: "โหลดงานที่ค้างอยู่ไม่ได้ \(t)") { Task { await desk.load() } } } }
                if !waiting.isEmpty { todo(waiting, orders: d.orders ?? []) }
                if !d.campaigns.isEmpty {
                    Card {
                        CardHead("แคมเปญที่เปิดอยู่") { router.go(.campaigns) }
                        Rows(d.campaigns) { CampaignLine(campaign: $0) }.padding(.vertical, -6)
                    }
                }
            } else { Card { RowSkeleton(rows: 3) }.accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") }
            Card {
                CardHead(waiting.isEmpty && (d?.campaigns.isEmpty ?? true) ? "เริ่มจากเล่าว่าอยากได้คลิปแบบไหน" : "หาครีเอเตอร์คนต่อไป", sub: "AI เลือกครีเอเตอร์ให้ไม่เกิน 5 คน พร้อมเหตุผล")
                BriefBox()
            }
            Card {
                CardHead("จ้างแบบอื่น")
                VStack(spacing: 0) {
                    Row(.megaphone, "ลงประกาศรอข้อเสนอ", action: { router.go(.jobNew) })
                    Hairline()
                    Row(.users, "จ้างหลายคนในแคมเปญเดียว", action: { router.go(.campaignNew(pack: nil)) })
                    Hairline()
                    Row(.layers, "ซื้อคลิปเหมาเป็นแพ็ก", action: { router.go(.packs) })
                }
                .padding(.vertical, -6)
            }
            manage(d)
        } trailing: { RoundButton("magnifyingglass", "หาครีเอเตอร์") { router.go(.employerFind) } }
        .task { await desk.load() }
    }

    private func todo(_ lines: [DeskData.Line], orders: [Order]) -> some View {
        Card {
            if orders.isEmpty { CardHead("รอคุณอยู่") } else { CardHead("รอคุณอยู่", more: "ออเดอร์ทั้งหมด") { router.go(.employerOrders) } }
            Rows(lines) { l in
                Row(l.icon, l.title, sub: l.text, action: { router.go(l.route) }) { if l.count > 0 { Count(l.count) } }.accessibilityValue(l.count > 0 ? "\(l.count) รายการ" : "")
            }
            .padding(.vertical, -6)
        }
    }

    /// the other screens of this area, each with what it holds now
    private func manage(_ d: DeskData?) -> some View {
        Card {
            CardHead("ดูแลงาน")
            VStack(spacing: 0) {
                link("ออเดอร์", d?.overview?.ordersActive, "รายการที่กำลังเดินอยู่", .employerOrders)
                link("ประกาศงาน", d?.overview?.jobsOpen, "ประกาศที่เปิดรับข้อเสนอ", .employerJobs)
                link("แคมเปญ", d.map { Double($0.campaigns.count) }, "แคมเปญที่เปิดอยู่", .campaigns)
                link("ครีเอเตอร์ที่เก็บไว้", d?.overview?.saved, "คน", .employerSaved)
                link("แพ็กเกจ", nil, "", .employerPlan)
                Row("ข้อมูลนายจ้าง", action: { router.go(.employerProfile) })
            }
            .padding(.vertical, -6)
        }
    }

    @ViewBuilder private func link(_ title: String, _ n: Double?, _ unit: String, _ route: Route) -> some View {
        Row(title, action: { router.go(route) }, trailing: {
            if let n, n > 0 { HStack(alignment: .firstTextBaseline, spacing: 5) { Text(Fmt.number(n)).font(.app(.body, .semibold)).foregroundStyle(.ink).monospacedDigit(); Text(unit).font(.app(.small)).foregroundStyle(.ink2) } }
        })
        Hairline()
    }
}
