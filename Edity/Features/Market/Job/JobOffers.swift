import SwiftUI

/// The offers a post received, for its owner: who, for how much, how soon; picking one makes an order.
struct JobOffers: View {
    let page: JobPage
    @Binding var picking: String?
    let changed: () async -> Void
    @State private var closing = false

    var body: some View {
        let j = page.job, offers = page.proposals
        Card(spacing: 14) {
            CardHead("ข้อเสนอ \(offers.count)", more: "ปิดรับ", action: j.isOpen ? { closing = true } : nil)
            FeatureJob(job: j)
            if offers.isEmpty {
                EmptyNote(.clock, j.isOpen ? "ยังไม่มีข้อเสนอ" : "ไม่มีข้อเสนอ", j.removed ? "ครีเอเตอร์ไม่เห็นประกาศนี้แล้ว จึงยื่นข้อเสนอเข้ามาไม่ได้" : j.isOpen ? "ครีเอเตอร์จะเห็นประกาศนี้ในหน้างานจากแบรนด์" : "ประกาศนี้ปิดรับไปโดยไม่มีข้อเสนอ ถ้ายังอยากหาครีเอเตอร์ ให้ลงประกาศใหม่", button: j.isOpen || j.removed ? nil : "ลงประกาศใหม่") { Router.shared.go(.jobEdit(j)) }
            } else {
                Rows(offers) { p in offer(p, alone: offers.count == 1) }
            }
        }
        .confirmationDialog("ปิดรับข้อเสนอ", isPresented: $closing, titleVisibility: .visible) {
            Button("ปิดรับข้อเสนอ", role: .destructive) { Task { do { try await API.tell("POST", "/v1/market/jobs/\(j.id)/close"); Toast.show("ปิดรับข้อเสนอแล้ว"); await changed() } catch { Problem.show(error) } } }
            Button("ยังก่อน", role: .cancel) {}
        } message: { Text("ครีเอเตอร์จะยื่นเพิ่มไม่ได้ และเปิดกลับมาใหม่ไม่ได้ ข้อเสนอที่ได้มาแล้วยังเลือกรับได้") }
    }

    private func offer(_ p: Proposal, alone: Bool) -> some View {
        let name = p.creator?.name ?? "ครีเอเตอร์คนนี้"
        return VStack(alignment: .leading, spacing: 12) {
            Button { Router.shared.go(.creator(p.creatorId)) } label: {
                Beside(alignment: .top, spacing: 12) {
                    Avatar(p.creator?.name ?? "?", size: 48)
                    VStack(alignment: .leading, spacing: 3) {
                        PersonName(p.creator?.name ?? "", verified: p.creator?.verified ?? false)
                        FactLine(p.creator.map { Labels.levelLabel[$0.level] }, p.creator?.platforms.top.flatMap { $0.followers > 0 ? "ผู้ติดตาม \(Fmt.count($0.followers))" : nil })
                        if let c = p.creator { Rating(c.rating, c.reviewCount) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    EndColumn(spacing: 2) { Text(Fmt.baht(p.price)).oneLine().font(.app(.heading, .semibold)).foregroundStyle(.ink); Text("ส่งใน \(Int(p.days)) วัน").font(.app(.small)).foregroundStyle(.ink2) }.monospacedDigit()
                }
                .contentShape(.rect)
            }
            .buttonStyle(RowPress())
            Text(p.message).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled)
            HStack(spacing: 8) {
                // the date goes under the button where there is no room beside it
                Flow(spacing: 12) {
                    if p.status == "accepted" { Tag("รับข้อเสนอนี้แล้ว", .good) } else if !page.job.removed {
                        ActionButton(p.price > 0 ? "รับข้อเสนอ ไปชำระเงิน" : "รับข้อเสนอ", busy: "กำลังสร้างออเดอร์", style: alone ? .ink : .line) {
                            guard picking == nil else { return }
                            picking = p.id
                            defer { picking = nil }
                            let r: OrderRoom = try await API.send("POST", "/v1/market/jobs/\(page.job.id)/proposals/\(p.id)/accept")
                            Router.shared.go(.order(r.order.id))
                            await changed()
                        }
                        .disabled(picking != nil && picking != p.id)
                    }
                    Text(Fmt.thai(p.createdAt)).font(.app(.small)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                SafetyMenu(what: .init(target: .user, id: p.creatorId, name: name), label: "รายงานครีเอเตอร์คนนี้", person: .init(id: p.creatorId, name: name), look: .plain, onBlocked: changed).padding(.leading, -8).padding(.trailing, -12)
            }
        }
        .padding(.vertical, 16)
    }
}

/// Paying to have a post shown first. The price and the number of days come from the server.
struct FeatureJob: View {
    let job: JobPost
    @State private var addon: PaymentCatalogAddon?
    var body: some View {
        if job.isOpen, job.isFeatured || AppConfig.shared.digitalSales {
            VStack(alignment: .leading, spacing: 8) {
                if job.isFeatured, let until = job.featuredUntil { Text("ประกาศนี้อยู่บนสุดถึง \(Fmt.thai(until)) พร้อมป้ายโปรโมต").font(.app(.small)).foregroundStyle(.ink2) }
                if let a = addon, AppConfig.shared.digitalSales {
                    Button("\(job.isFeatured ? "ต่ออีก \(Int(a.days)) วัน" : "ดันขึ้นบนสุด") \(Fmt.baht(a.priceThb))") { Router.shared.sheet = .checkout(.jobFeatured, itemId: job.id) }.buttonStyle(.line)
                    if !job.isFeatured { Text("แสดงก่อนประกาศอื่น \(Int(a.days)) วัน พร้อมป้ายโปรโมต").font(.app(.small)).foregroundStyle(.ink2) }
                }
            }
            .task { if addon == nil, let c: PaymentCatalog = try? await API.get("/v1/payments/catalog"), c.mode != .closed { addon = c.addons.first { $0.kind == "job_featured" } } }
        }
    }
}
