import SwiftUI

/// One creator of a campaign: where they stand, the parcel, the draft and the post, and the next thing to press.
struct CampaignMemberRow: View {
    let detail: CampaignDetail
    let member: CampaignMember
    let feePct: Double
    let changed: () async -> Void
    @State private var hiring = false
    @State private var shipping = false
    @State private var removing = false
    private var router: Router { .shared }
    private var campaign: Campaign { detail.campaign }
    private var name: String { member.creator?.name ?? "ครีเอเตอร์คนนี้" }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            person
            VStack(alignment: .leading, spacing: 4) {
                Tag(state, tone)
                if let o = member.order, canShip, let due = o.dueAt, !due.isEmpty { Text("ส่งร่างภายใน \(Fmt.thai(due))").font(.app(.small)).foregroundStyle(.ink2) }
                if member.order == nil, !member.message.isEmpty { Text("“\(member.message)”").font(.app(.small)).foregroundStyle(.ink2).lineLimit(4) }
            }
            if let o = member.order { parcel(o); clip(o) }
            actions
        }
        .padding(.vertical, 16)
        .sheet(isPresented: $hiring) { HirePanel(detail: detail, member: member, name: name, feePct: feePct, done: changed) }
        .sheet(isPresented: $shipping) { if let o = member.order { TrackingPanel(order: o, name: name, done: changed) } }
        .confirmationDialog("เอา \(name) ออกจากแคมเปญ", isPresented: $removing, titleVisibility: .visible) {
            Button("เอาออก", role: .destructive) { remove() }
            Button("เก็บไว้", role: .cancel) {}
        } message: { Text(member.status == .invited ? "คำชวนจะถูกยกเลิก ชวนใหม่ภายหลังได้" : "จะหายจากรายชื่อนี้ ชวนใหม่ภายหลังได้") }
    }

    private var person: some View {
        Button { if let c = member.creator { router.go(.creator(c.handle)) } } label: {
            HStack(spacing: 12) {
                Avatar(member.creator?.name ?? "?", image: member.creator?.avatar)
                VStack(alignment: .leading, spacing: 2) {
                    if let c = member.creator { PersonName(c.name, verified: c.verified, demo: c.demo) } else { Text("ครีเอเตอร์ที่ปิดบัญชีแล้ว").font(.app(.body, .medium)).foregroundStyle(.ink) }
                    Text(price).font(.app(.small)).foregroundStyle(.ink2).monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if member.creator != nil { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).accessibilityHidden(true) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(RowPress()).disabled(member.creator == nil).accessibilityHint("เปิดโปรไฟล์")
    }

    private var price: String {
        let p = member.order?.price ?? member.price ?? campaign.budgetPerCreator
        let theirs = member.order == nil && member.price != nil && member.price != campaign.budgetPerCreator
        return (p > 0 ? Fmt.baht(p) : "แลกสินค้า") + (theirs ? " ที่ครีเอเตอร์เสนอ" : "")
    }

    private var state: String { if let o = member.order, member.status != .shipped { Labels.orderStatus[o.status] } else { Labels.campaignMemberStatus[member.status] } }
    private var canShip: Bool { member.order.map { $0.status == .inProgress || $0.status == .revisionRequested } ?? false }
    private var myMove: Bool { member.order.map { $0.stuck != true && [.awaitingPayment, .draftSubmitted, .posted].contains($0.status) } ?? false }
    /// sky waits for the employer, green is done, red has a problem
    private var tone: Tag.Tone {
        guard let s = member.order?.status else { return member.status == .applied && campaign.jobRemoved != true ? .sky : .plain }
        return s == .completed ? .good : s == .disputed ? .bad : myMove ? .sky : .plain
    }

    @ViewBuilder private func parcel(_ o: CampaignMemberOrder) -> some View {
        if !o.trackingNo.isEmpty {
            HStack(spacing: 4) {
                CopyLine(o.carrier.isEmpty ? "เลขพัสดุ" : o.carrier, o.trackingNo, said: "คัดลอกเลขพัสดุแล้ว")
                if canShip { TextLink("แก้") { shipping = true }.padding(.horizontal, 10).accessibilityLabel("แก้เลขพัสดุ") }
            }
        } else if campaign.sendsProduct {
            if canShip { Button("ใส่เลขพัสดุ") { shipping = true }.buttonStyle(.lineSmall) }
            else if o.status == .awaitingPayment { Text("สินค้าส่งได้หลังชำระเงิน").font(.app(.small)).foregroundStyle(.ink2) }
        }
    }

    @ViewBuilder private func clip(_ o: CampaignMemberOrder) -> some View {
        let post = safeLink(o.postUrl), draft = o.reviewToken.flatMap { $0.isEmpty ? nil : $0 }
        if draft != nil || post != nil {
            Flow(spacing: 20) {
                if let draft { TextLink("เปิดร่างคลิป") { router.go(.review(token: draft)) } }
                if let post { TextLink("ดูโพสต์จริง") { UIApplication.shared.open(post) } }
            }
        }
        if !o.sparkCode.isEmpty { CopyLine("โค้ด Spark Ads", o.sparkCode, said: "คัดลอกโค้ดแล้ว") }
    }

    @ViewBuilder private var actions: some View {
        if let o = member.order {
            let label = switch o.status { case _ where o.stuck == true: "ไปต่อไม่ได้ ดูออเดอร์"; case .awaitingPayment: member.creator?.demo == true ? "ซ้อมจ่าย" : "ชำระคนนี้"; case .draftSubmitted: "ตรวจร่าง"; case .posted: "ยืนยันโพสต์"; default: "เปิดห้องงาน" }
            if myMove { Button(label) { router.go(.order(o.id)) }.buttonStyle(.lineSmall) } else { TextLink(label) { router.go(.order(o.id)) } }
        } else {
            HStack(spacing: 20) {
                if member.status == .applied, !campaign.ended, campaign.jobRemoved != true { Button("จ้างคนนี้") { hiring = true }.buttonStyle(.lineSmall) }
                Button("เอาออก") { removing = true }.font(.app(.small, .medium)).foregroundStyle(.ink2).buttonStyle(Press()).frame(minHeight: Metrics.touch).contentShape(.rect).accessibilityLabel("เอา \(name) ออก")
            }
        }
    }

    private func remove() {
        Task {
            do {
                try await API.tell("DELETE", "/v1/employer/campaigns/\(campaign.id)/members/\(member.id)")
                Toast.show("เอา \(name) ออกแล้ว")
                await changed()
            } catch { Problem.show(error) }
        }
    }
}

/// a code or a number that is copied with one press
struct CopyLine: View {
    let title: String, text: String, said: String
    init(_ title: String, _ text: String, said: String) { self.title = title; self.text = text; self.said = said }
    var body: some View {
        Button { copy(text, said) } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 0) { Text(title).font(.app(.tiny)).foregroundStyle(.ink2); Text(text).font(.app(.label, .medium)).foregroundStyle(.ink).monospacedDigit().multilineTextAlignment(.leading) }
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "doc.on.doc").font(.system(size: 14, weight: .medium)).foregroundStyle(.ink2).accessibilityHidden(true)
            }
            .plate(12).contentShape(.rect)
        }
        .buttonStyle(Press()).accessibilityLabel("คัดลอก\(title) \(text)")
    }
}
