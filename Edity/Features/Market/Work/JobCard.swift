import SwiftUI

/// A job as a post in a feed: who is hiring and when, the words as they were written, the pictures, then what it pays and
/// how to answer. The same card shows how a post will look while it is being written; nothing in that one can be pressed.
struct JobCard: View {
    let job: JobPost
    /// this person's offer is in
    var applied = false
    /// the picked pictures of a post that is still being written
    var draft: [PostPhoto]?
    /// whoever posted it was blocked
    var onBlocked: () async -> Void = {}
    var onSent: () async -> Void = {}
    @State private var session = Session.shared

    private var name: String { job.employer?.name ?? job.brandName }
    private var own: Bool { session.user?.id == job.ownerId }

    var body: some View {
        Card(spacing: 14) {
            head
            if job.isFeatured || job.isRush { HStack(spacing: 6) { if job.isRush { Tag("งานด่วน", .warn) }; if job.isFeatured { Tag("โปรโมต") } } }
            VStack(alignment: .leading, spacing: 4) {
                let title = Text(job.title).font(.app(.lead, .semibold)).foregroundStyle(.ink).multilineTextAlignment(.leading)
                if draft == nil { Button(action: open) { title }.buttonStyle(Press()).accessibilityAddTraits(.isHeader) } else { title }
                PostText(job.body)
            }
            Photos(draft ?? job.images.map(PostPhoto.init(address:)), of: job.title)
            JobFacts(job: job, writing: draft != nil)
            if draft == nil { JobAnswer(job: job, own: own, applied: applied, sent: onSent) }
        }
        .contentShape(.rect).onTapGesture(perform: open)
        .allowsHitTesting(draft == nil)
    }

    private func open() { if draft == nil { Router.shared.go(.job(job.id)) } }

    private var head: some View {
        HStack(alignment: .top, spacing: 12) {
            Avatar(name, image: job.employer?.logo)
            VStack(alignment: .leading, spacing: 1) {
                PersonName(name, verified: job.employer?.verified ?? false)
                FactLine(draft != nil ? "เมื่อสักครู่" : Fmt.ago(job.createdAt), Labels.marketCategories[job.category], job.goal.flatMap { $0 == .organic ? nil : Labels.jobGoal[$0] })
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if draft == nil, !own {
                SafetyMenu(what: .init(target: .job, id: job.id, name: job.title), label: "รายงานประกาศนี้", person: .init(id: job.ownerId, name: name), look: .plain, onBlocked: onBlocked).padding(.top, -6).padding(.trailing, -10)
            }
        }
    }
}

/// The writer's own line breaks, four lines of them until asked for the rest.
struct PostText: View {
    let text: String
    @State private var open = false
    @State private var cut = false
    init(_ text: String) { self.text = text }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            words.lineLimit(open ? nil : 4).frame(maxWidth: .infinity, alignment: .leading)
                // does all of it fit where the four lines stand
                .background { if !open { ViewThatFits(in: .vertical) { words.hidden().onAppear { cut = false }; Color.clear.onAppear { cut = true } }.accessibilityHidden(true) } }
            if cut, !open { Button { withAnimation(.move) { open = true } } label: { Text("ดูเพิ่มเติม").font(.app(.body, .medium)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).padding(.bottom, -8) }
        }
    }
    private var words: some View { Text(text).font(.app(.body)).foregroundStyle(.n700) }
}

/// What the job pays and asks for, two facts beside each other under the money.
private struct JobFacts: View {
    let job: JobPost
    let writing: Bool
    @Environment(\.dynamicTypeSize) private var type
    private struct Fact: Identifiable { let id: String; var value = "" }

    private var facts: [Fact] {
        var f = [Fact(id: "ส่งงานภายใน", value: Fmt.thai(job.due)), Fact(id: "รับ", value: "\(max(1, Int(job.creatorsWanted))) คน")]
        if job.followerMin > 0 { f.append(Fact(id: "ผู้ติดตาม", value: "\(Fmt.count(job.followerMin)) ขึ้นไป")) }
        if job.sendsProduct { f.append(Fact(id: "สินค้า", value: "ร้านส่งให้")) }
        if (job.sparkAdsDays ?? 0) > 0 { f.append(Fact(id: "ยิงแอด", value: adRights(job.sparkAdsDays))) }
        if !job.platforms.isEmpty { f.append(Fact(id: "ลงที่")) }
        return f
    }
    private var missing: Bool { writing && job.budgetMax <= 0 && [DealType.paid, .retainer].contains(job.dealType) }

    var body: some View {
        let all = facts, across = type.isAccessibilitySize ? 1 : 2
        VStack(alignment: .leading, spacing: 12) {
            cell(job.dealType == .retainer ? Labels.dealTypes[DealType.retainer] : job.creatorsWanted > 1 ? "งบต่อคน" : "งบ") {
                Text(missing ? "ยังไม่ได้ใส่" : job.budget).font(.app(job.budgetMax > 0 ? .heading : .body, job.budgetMax > 0 ? .semibold : .regular))
            }
            Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 12) {
                ForEach(Array(stride(from: 0, to: all.count, by: across)), id: \.self) { i in
                    GridRow {
                        ForEach(all[i..<min(i + across, all.count)]) { f in
                            cell(f.id) { if f.value.isEmpty { PlatformMarks(job.platforms).frame(minHeight: 24) } else { Text(f.value) } }
                        }
                    }
                }
            }
        }
        .plate()
    }

    private func cell(_ name: String, @ViewBuilder _ value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 1) { Text(name).font(.app(.tiny)).foregroundStyle(.ink2); value() }
            .font(.app(.body)).monospacedDigit().foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
}

/// The foot of a post: how many answered, sharing it, and the creator's own answer without leaving the feed.
private struct JobAnswer: View {
    let job: JobPost
    let own: Bool, applied: Bool
    let sent: () async -> Void
    @State private var session = Session.shared
    @State private var offering = false

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 2) { count; Spacer(minLength: 8); share; answer }
            VStack(alignment: .leading, spacing: 6) { count; Flow(spacing: 6) { answer; share } }
        }
        .padding(.bottom, -4)
        .sheet(isPresented: $offering) { OfferSheet(job: job, sent: sent) }
    }

    private var count: some View {
        // an offer sent since the list was read is not in its number yet
        let n = Int(job.proposalCount) + (applied && job.applied != true ? 1 : 0)
        return Text(!job.isOpen ? "ปิดรับแล้ว" : n > 0 ? "\(n) คนยื่นข้อเสนอ" : "ยังไม่มีคนยื่น").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
    }
    private var share: some View {
        PageLink("/jobs/\(job.id)", job.title).link {
            Label("แชร์", systemImage: "square.and.arrow.up").font(.app(.small, .medium)).foregroundStyle(.n700).padding(.horizontal, 10).frame(minHeight: Metrics.touch).contentShape(.rect)
        }
    }
    @ViewBuilder private var answer: some View {
        if own { Button("ดูข้อเสนอ") { Router.shared.go(.job(job.id)) }.buttonStyle(.lineSmall) }
        else if applied {
            HStack(spacing: 6) { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)); Text("ยื่นแล้ว") }.font(.app(.small, .medium)).foregroundStyle(.good).padding(.horizontal, 10).frame(minHeight: Metrics.touch)
                .accessibilityElement(children: .combine).transition(Motion.less ? .opacity : .scale(scale: 0.7).combined(with: .opacity))
        } else if job.isOpen, session.ready {
            Button("ยื่นข้อเสนอ") { if session.signedIn { offering = true } else { Router.shared.signIn { offering = true } } }.buttonStyle(.lineSmall)
        }
    }
}
