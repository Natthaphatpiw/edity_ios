import SwiftUI

/// The employer's own job posts: open ones first with their offers, closed ones folded away.
struct EmployerJobsScreen: View {
    private struct Mine: Decodable {
        var posted: [JobPost] = []
        enum CodingKeys: CodingKey { case posted }
        init(from decoder: Decoder) throws { posted = try decoder.container(keyedBy: CodingKeys.self).loose(.posted) ?? [] }
    }
    @State private var list = Loader<[JobPost]> { (try await API.get("/v1/market/jobs/mine") as Mine).posted }
    /// what showing a post first costs; nil when payments are closed
    @State private var addon: PaymentCatalogAddon?
    @State private var showClosed = false

    var body: some View {
        EmployerGate {
            Screen("ประกาศงาน", refresh: { await list.load() }) {
                Load(list) { posted in
                    if posted.isEmpty {
                        Card { EmptyNote(.megaphone, "ยังไม่มีประกาศงาน", "เล่างานครั้งเดียว บอกงบและวันส่งงาน ครีเอเตอร์ที่สนใจจะยื่นข้อเสนอพร้อมราคาเข้ามา คุณเลือกคนที่ชอบ แล้วจ่ายผ่าน Safe Pay ลงประกาศไม่มีค่าใช้จ่าย", button: "ลงประกาศงาน") { Router.shared.go(.jobNew) } }
                    } else { posts(posted.filter(\.isOpen), posted.filter { !$0.isOpen && !$0.removed }, removed: posted.filter(\.removed)) }
                } skeleton: { Card { RowSkeleton(rows: 3) } }
            } trailing: { RoundButton("plus", "ลงประกาศงาน", ink: true) { Router.shared.go(.jobNew) } }
            .onPaid(.jobFeatured) { await list.load() }
            .task {
                guard addon == nil, let c: PaymentCatalog = try? await API.get("/v1/payments/catalog"), c.mode != "closed" else { return }
                addon = c.addons.first { $0.kind == "job_featured" }
            }
        }
    }

    @ViewBuilder private func posts(_ open: [JobPost], _ closed: [JobPost], removed: [JobPost]) -> some View {
        Text("ประกาศที่คุณลงไว้ และข้อเสนอที่ครีเอเตอร์ยื่นเข้ามา ราคาที่แต่ละคนเสนอมีแค่คุณที่เห็น").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
        Card {
            CardHead("เปิดรับข้อเสนออยู่ \(open.count)")
            if open.isEmpty { Text("ตอนนี้ไม่มีประกาศที่เปิดอยู่ ลงประกาศใหม่ได้จากปุ่มด้านบน").font(.app(.body)).foregroundStyle(.ink2) }
            else { Rows(open) { j in OpenJobRow(job: j, addon: addon) { await list.load() } }.padding(.vertical, -4) }
        }
        if !removed.isEmpty {
            Card(spacing: 4) {
                CardHead("\(RemovedTag.text) \(removed.count)", sub: "มีแค่คุณที่ยังเห็นประกาศเหล่านี้ จ้างจากประกาศไม่ได้ งานที่จ่ายเงินแล้วทำต่อได้ตามเดิม")
                Rows(removed) { j in Row(j.title, sub: "ได้ \(Int(j.proposalCount)) ข้อเสนอ ลงเมื่อ \(Fmt.thai(j.createdAt))", action: { Router.shared.go(.job(j.id)) }) }
            }
        }
        if !closed.isEmpty {
            Card(spacing: 4) {
                Button { withAnimation(.move) { showClosed.toggle() } } label: {
                    HStack {
                        Text("ประกาศที่ปิดรับแล้ว \(closed.count)").font(.app(.heading, .semibold)).foregroundStyle(.ink)
                        Spacer()
                        Image(systemName: "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).rotationEffect(.degrees(showClosed ? 180 : 0))
                    }
                    .frame(minHeight: Metrics.touch).contentShape(.rect)
                }
                .buttonStyle(RowPress()).accessibilityValue(showClosed ? "เปิดอยู่" : "ปิดอยู่")
                if showClosed { Rows(closed) { j in Row(j.title, sub: "ปิดรับแล้ว ได้ \(Int(j.proposalCount)) ข้อเสนอ ลงเมื่อ \(Fmt.thai(j.createdAt))", action: { Router.shared.go(.job(j.id)) }) } }
            }
        }
    }
}

private struct OpenJobRow: View {
    let job: JobPost
    let addon: PaymentCatalogAddon?
    let changed: () async -> Void
    @State private var closing = false

    var body: some View {
        let n = Int(job.proposalCount)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 4) {
                Button { Router.shared.go(.job(job.id)) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(job.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                        FactLine(Labels.marketCategories[job.category], job.goal.map { Labels.jobGoal[$0] }, "งบ \(budget)", "ส่งงานภายใน \(Fmt.thai(job.due))")
                        Flow(spacing: 6) {
                            Tag(n > 0 ? "\(n) ข้อเสนอ" : "ยังไม่มีข้อเสนอ", n > 0 ? .sky : .plain)
                            if job.isFeatured { Tag("โปรโมต") }
                            if job.isRush { Tag("งานด่วน", .warn) }
                        }
                    }
                    .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(RowPress())
                Menu {
                    Button(n > 0 ? "ดูข้อเสนอ" : "ดูประกาศ", systemImage: "doc.text") { Router.shared.go(.job(job.id)) }
                    Button("ปิดรับข้อเสนอ", systemImage: "lock", role: .destructive) { closing = true }
                } label: { MoreDots() }.accessibilityLabel("ตัวเลือกของ \(job.title)").padding(.top, -10)
            }
            Button(n > 0 ? "ดูข้อเสนอ" : "ดูประกาศ") { Router.shared.go(.job(job.id)) }.buttonStyle(.lineSmall)
            feature
        }
        .padding(.vertical, 16)
        .swipes([SwipeAction("ปิดรับ", "lock.fill") { closing = true }])
        .sheet(isPresented: $closing) {
            AskPanel(title: "ปิดรับข้อเสนอ", text: n > 0 ? "ครีเอเตอร์จะยื่นเพิ่มไม่ได้ และเปิดกลับมาใหม่ไม่ได้ ข้อเสนอที่ได้มาแล้วยังเลือกรับได้เหมือนเดิม" : "หลังปิดแล้วเปิดกลับมาใหม่ไม่ได้ ถ้ายังอยากหาครีเอเตอร์ต้องลงประกาศใหม่", yes: "ปิดรับข้อเสนอ", no: "ยังไม่ปิด") { try await close() }
        }
    }

    private var budget: String { job.budgetMax <= 0 ? "ไม่ได้ระบุงบ" : job.budgetMin <= 0 ? Fmt.baht(job.budgetMax) : Fmt.baht(job.budgetMin, job.budgetMax) }

    /// paying to have the post shown first; the price and the days come from the server
    @ViewBuilder private var feature: some View {
        if job.isFeatured, let until = job.featuredUntil { Text("ประกาศนี้อยู่บนสุดถึง \(Fmt.thai(until)) พร้อมป้ายโปรโมต").font(.app(.small)).foregroundStyle(.ink2) }
        if let a = addon, AppConfig.shared.digitalSales {
            VStack(alignment: .leading, spacing: 4) {
                Button { Router.shared.sheet = .checkout(.jobFeatured, itemId: job.id) } label: {
                    HStack(spacing: 8) { Duo(.megaphone, 18); Text("\(job.isFeatured ? "ต่ออีก \(Int(a.days)) วัน" : "ดันขึ้นบนสุด") \(Fmt.baht(a.priceThb))") }
                }
                .buttonStyle(.lineSmall)
                if !job.isFeatured { Text("แสดงก่อนประกาศอื่น \(Int(a.days)) วัน").font(.app(.small)).foregroundStyle(.ink2) }
            }
        }
    }

    private func close() async throws {
        try await API.tell("POST", "/v1/market/jobs/\(job.id)/close")
        Toast.show("ปิดรับข้อเสนอแล้ว")
        Task { await changed(); await Waiting.shared.load(force: true) }
    }
}
