import SwiftUI

/// One job post on the board: who it is for, what is wanted, and what it pays.
struct JobCard: View {
    let job: JobPost
    var body: some View {
        Button { Router.shared.go(.job(job.id)) } label: {
            Card(spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Avatar(job.brandName)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(job.title).font(.app(.lead, .medium)).foregroundStyle(.ink).lineLimit(3)
                        FactLine(job.brandName, Labels.marketCategories[job.category], job.goal.flatMap { $0 == .organic ? nil : Labels.jobGoal[$0] })
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if job.isFeatured || job.isRush { HStack(spacing: 6) { if job.isRush { Tag("งานด่วน", .warn) }; if job.isFeatured { Tag("โปรโมต") } } }
                Text(job.body).font(.app(.small)).foregroundStyle(.n700).lineLimit(2)
                HStack(spacing: 10) {
                    PlatformMarks(job.platforms)
                    FactLine(job.followerMin > 0 ? "ผู้ติดตาม \(Fmt.count(job.followerMin)) ขึ้นไป" : nil, job.creatorsWanted > 1 ? "รับ \(Int(job.creatorsWanted)) คน" : nil, job.sendsProduct ? "ส่งสินค้าให้" : nil, (job.sparkAdsDays ?? 0) > 0 ? adRights(job.sparkAdsDays) : nil)
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(job.budget).font(.app(job.budgetMax > 0 ? .heading : .label, .semibold)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("ส่งงาน \(Fmt.thai(job.due))").foregroundStyle(.ink)
                        Text(job.isOpen ? (job.proposalCount > 0 ? "\(Int(job.proposalCount)) ข้อเสนอ" : "ยังไม่มีคนยื่น") : "ปิดรับแล้ว").foregroundStyle(.ink2)
                    }
                    .font(.app(.small))
                }
                .monospacedDigit().plate()
            }
            .multilineTextAlignment(.leading)
        }
        .buttonStyle(Press())
    }
}
