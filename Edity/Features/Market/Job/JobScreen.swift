import SwiftUI

/// One job post. A creator reads the work and sends an offer; whoever posted it sees the offers and picks.
struct JobScreen: View {
    let id: String
    @State private var page: Loader<JobPage>
    @State private var session = Session.shared
    @State private var offering = false
    @State private var picking: String?

    init(id: String) { self.id = id; _page = State(initialValue: Loader { try await API.get("/v1/market/jobs/\(id)") }) }

    var body: some View {
        Screen("ประกาศงาน", refresh: { await page.load() }) {
            Load(page) { d in content(d) } skeleton: { Bone(width: 260, height: 26); CardBones(count: 3, height: 210) }
        } trailing: {
            if let d = page.value, !d.job.removed { ShareRound("/jobs/\(d.job.id)", d.job.title) }
            if let d = page.value, !d.isOwner {
                SafetyMenu(what: .init(target: .job, id: d.job.id, name: d.job.title), label: "รายงานประกาศนี้", person: .init(id: d.job.ownerId, name: d.job.brandName)) { Router.shared.back() }
            }
        } bottom: {
            if let d = page.value, !d.isOwner, d.job.isOpen, d.mine == nil { offerButton(d.job) }
        }
        .sheet(isPresented: $offering) { if let d = page.value { OfferSheet(job: d.job) { await page.load() } } }
        .onChange(of: session.user?.id) { _, _ in Task { await page.load() } }
        .onPaid(.jobFeatured, id) { await page.load() }
        .task { await Fees.shared.load() }
    }

    @ViewBuilder private func content(_ d: JobPage) -> some View {
        let j = d.job
        VStack(alignment: .leading, spacing: 10) {
            Text(j.title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            HStack(spacing: 12) {
                Avatar(j.employer?.name ?? j.brandName, image: j.employer?.logo, size: 40)
                VStack(alignment: .leading, spacing: 1) { PersonName(j.brandName, verified: j.employer?.verified ?? false); FactLine(Fmt.ago(j.createdAt), Labels.marketCategories[j.category]) }.frame(maxWidth: .infinity, alignment: .leading)
            }
            if j.isRush || j.isFeatured { HStack(spacing: 6) { if j.isRush { Tag("งานด่วน", .warn) }; if j.isFeatured { Tag("โปรโมต") } } }
        }
        .padding(.horizontal, 2)
        if j.removed { RemovedNote(.job) }
        if let mine = d.mine { sent(mine) }
        if d.isOwner { JobOffers(page: d, picking: $picking) { await page.load() }; JobMoneyCard(job: j) } else { JobMoneyCard(job: j) }
        JobBriefCard(job: j, isOwner: d.isOwner)
        if let e = d.employer { EmployerCard(employer: e, isOwner: d.isOwner) }
    }

    private func sent(_ p: Proposal) -> some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                Duo(.chatCheck, 26)
                VStack(alignment: .leading, spacing: 3) {
                    Text("คุณยื่นข้อเสนอแล้ว").font(.app(.lead, .semibold)).foregroundStyle(.ink)
                    Text("เสนอ \(Fmt.baht(p.price)) ส่งใน \(Int(p.days)) วัน " + (p.status == "accepted" ? "แบรนด์รับข้อเสนอแล้ว ดูที่ออเดอร์ของคุณ" : "รอแบรนด์ตัดสินใจ")).font(.app(.small)).foregroundStyle(.ink2)
                }
            }
            if p.status == "accepted" { Button("ไปที่ออเดอร์ของคุณ") { Router.shared.go(to: .chats) }.buttonStyle(.line) }
        }
    }

    @ViewBuilder private func offerButton(_ j: JobPost) -> some View {
        if session.ready {
            Button(session.signedIn ? "ยื่นข้อเสนอ" : "เข้าสู่ระบบเพื่อยื่นข้อเสนอ") { if session.signedIn { offering = true } else { Router.shared.signIn { offering = true } } }.buttonStyle(.inkLarge)
        }
    }
}

struct JobPage: Decodable {
    var job: JobPost
    var isOwner: Bool
    var proposals: [Proposal]
    var employer: EmployerPublic?
    /// the offer this person sent
    @MainActor var mine: Proposal? { isOwner ? nil : proposals.first { p in Session.shared.user?.creatorId.map { $0 == p.creatorId } ?? false } }
}

struct JobMoneyCard: View {
    let job: JobPost
    var body: some View {
        Card(.sky, spacing: 4) {
            Text(job.creatorsWanted > 1 ? "งบประมาณต่อคน" : "งบประมาณ").font(.app(.small)).foregroundStyle(.n700)
            Text(job.budget).font(.app(job.budgetMax > 0 ? .title : .lead, .semibold)).monospacedDigit().foregroundStyle(.ink).padding(.bottom, 6)
            if let g = job.goal, Labels.jobGoal.has(g.rawValue) { Pair("แบบของงาน", Labels.jobGoal[g]) }
            if Labels.dealTypes.has(job.dealType.rawValue) { Pair("ค่าตอบแทน", Labels.dealTypes[job.dealType]) }
            Pair("รับ", "\(max(1, Int(job.creatorsWanted))) คน")
            Pair("ส่งงานภายใน", Fmt.thai(job.due))
            Pair("ข้อเสนอ", "\(Int(job.proposalCount)) รายการ")
            Pair("สถานะ", job.removed ? RemovedTag.text : job.isOpen ? "เปิดรับข้อเสนอ" : "ปิดรับแล้ว")
        }
    }
}

private struct JobBriefCard: View {
    let job: JobPost
    let isOwner: Bool
    @State private var fees = Fees.shared
    @State private var agreement = false

    var body: some View {
        let brief = job.brief
        Card(spacing: 16) {
            CardHead("รายละเอียดงาน")
            // a campaign writes its post from the same brief: showing both would say everything twice
            if !(job.campaignId != nil && !brief.isEmpty) { Text(job.body).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled) }
            Photos(job.images, of: job.title)
            part("สิ่งที่ต้องส่ง") { Points(job.deliverables) }
            BriefFacts(brief: brief, evergreen: job.evergreen ?? false, threeHooks: job.threeHooks ?? false)
            VStack(spacing: 0) {
                Pair("สินค้า", job.sendsProduct ? "ร้านส่งสินค้าให้" : "ไม่ได้ส่งสินค้าให้")
                Pair("สิทธิ์ยิงแอด", (job.sparkAdsDays ?? 0) > 0 ? adRights(job.sparkAdsDays) : "ไม่รวม")
                if !job.usageRights.isEmpty { Pair("ใช้คลิปที่อื่น", job.usageRights) }
                if job.editableHandoff ?? false { Pair("ไฟล์โปรเจกต์", isOwner ? "ขอด้วย +\(Fmt.baht(fees.now.editableHandoffThb)) ต่อคน" : "ส่งให้แบรนด์ด้วย ได้เพิ่ม \(Fmt.baht(fees.now.editableHandoffCreatorThb))") }
                Pair("ช่องทาง", job.platforms.map { Labels.platforms[$0] }.joined(separator: ", "))
                Pair("ผู้ติดตามขั้นต่ำ", job.followerMin > 0 ? Fmt.count(job.followerMin) : "ไม่กำหนด")
            }
            .plate()
            if let t = job.agreementText, !t.isEmpty {
                DisclosureGroup(isExpanded: $agreement) { Text(t).font(.app(.small)).foregroundStyle(.ink).textSelection(.enabled).plate().padding(.top, 6) } label: { Text("ข้อตกลงเพิ่มเติมจากแบรนด์").font(.app(.body, .medium)).foregroundStyle(.ink).frame(minHeight: Metrics.touch) }.tint(.ink2)
            }
            if let u = safeLink(job.referenceUrl) { part("คลิปตัวอย่างแนวที่อยากได้") { Link(shortLink(u), destination: u).font(.app(.body, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) } }
        }
    }

    private func part(_ title: String, @ViewBuilder _ value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(title).font(.app(.body, .semibold)).foregroundStyle(.ink); value() }
    }
}

/// who is hiring, as creators see it: only what the employer made public
private struct EmployerCard: View {
    let employer: EmployerPublic
    let isOwner: Bool
    var body: some View {
        let e = employer
        Card(spacing: 14) {
            CardHead("นายจ้าง", more: "แก้ไข", action: isOwner ? { Router.shared.go(.employerProfile) } : nil)
            HStack(spacing: 14) {
                Avatar(e.name, image: e.logo, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    PersonName(e.name, verified: e.verified, step: .lead)
                    FactLine(Labels.employerKinds[e.kind], e.city, e.verified ? "ยืนยันตัวตนแล้ว" : nil)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            FactLine("ลงประกาศแล้ว \(Int(e.jobsPosted)) งาน", e.hires > 0 ? "จ้างผ่าน Edity แล้ว \(Int(e.hires)) งาน" : "ยังไม่เคยจ้างผ่าน Edity")
            if !e.about.isEmpty { Text(e.about).font(.app(.body)).foregroundStyle(.ink) }
            if safeLink(e.shopUrl) != nil || safeLink(e.website) != nil {
                VStack(alignment: .leading, spacing: 0) {
                    if let u = safeLink(e.shopUrl) { Link("ร้าน: \(shortLink(u))", destination: u).frame(minHeight: Metrics.touch) }
                    if let u = safeLink(e.website) { Link("เว็บไซต์: \(shortLink(u))", destination: u).frame(minHeight: Metrics.touch) }
                }
                .font(.app(.small, .medium)).foregroundStyle(.skyDeep).lineLimit(1)
            }
        }
    }
}
