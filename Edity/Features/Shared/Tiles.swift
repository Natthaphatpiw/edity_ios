import SwiftUI

/// A template's cover with its name, length and price. One frame for every ratio, so a row keeps one edge.
struct TemplateTile: View {
    let template: ClipTemplate
    var owned = false
    var body: some View {
        Button { Router.shared.go(.template(template.id)) } label: {
            VStack(alignment: .leading, spacing: 3) {
                Picture(template.cover).aspectRatio(9 / 16, contentMode: .fit).background(.ink).clipShape(.rect(cornerRadius: 18, style: .continuous)).padding(.bottom, 5)
                Text(template.title).font(.app(.label, .medium)).foregroundStyle(.ink).lineLimit(1)
                HStack(spacing: 6) {
                    Text("\(Int(template.slotCount)) ช่อง \(Int(template.duration.rounded())) วินาที").lineLimit(1)
                    Spacer(minLength: 0)
                    Text(price).foregroundStyle(template.price > 0 ? .ink : .ink2).fixedSize()
                }
                .font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                if template.source == .community { HStack(spacing: 6) { Text("@\(template.author.handle)").font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(1); SampleTag() } }
            }
            .multilineTextAlignment(.leading)
        }
        .buttonStyle(Press())
    }
    private var price: String { template.price <= 0 ? "ฟรี" : owned ? "ปลดล็อกแล้ว" : "\(Fmt.number(template.creditPrice ?? 12)) เครดิต" }
}

/// One job post in a list inside a card.
struct JobRow: View {
    let job: JobPost
    var body: some View {
        Button { Router.shared.go(.job(job.id)) } label: {
            Beside(alignment: .top, spacing: 14) {
                Avatar(job.brandName)
                VStack(alignment: .leading, spacing: 2) {
                    Text(job.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    Text("\(job.brandName) ส่งงาน \(Fmt.thai(job.due))").font(.app(.small)).foregroundStyle(.ink2).lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(Fmt.baht(job.budgetMax)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 12).contentShape(.rect)
        }
        .buttonStyle(RowPress())
    }
}

/// the credits pill and the bell at the right of the home screen's top bar
struct AccountPills: View {
    @Environment(\.dynamicTypeSize) private var type
    @State private var session = Session.shared
    @State private var waiting = Waiting.shared
    var body: some View {
        HStack(spacing: 8) {
            if let u = session.user {
                Button { Router.shared.go(.credits) } label: { Text(type.isAccessibilitySize && creditLabel(u).hasSuffix("เครดิต") ? Fmt.number(u.credits) : creditLabel(u)).font(.app(.small, .medium)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(.ink).padding(.horizontal, 18).frame(minHeight: 48).background(.white.opacity(0.72), in: .capsule).overlay(Capsule().strokeBorder(.white, lineWidth: 1)) }.buttonStyle(Press()).accessibilityLabel(creditLabel(u))
                Button { Router.shared.sheet = .waiting } label: { Duo(.bell, 22).frame(width: 48, height: 48).background(.white, in: .circle).lift().overlay(alignment: .topTrailing) { if waiting.total > 0 { Count(waiting.total, onIcon: true).offset(x: 3, y: -3) } } }
                    .buttonStyle(Press()).accessibilityLabel(waiting.total > 0 ? "การแจ้งเตือน มี \(waiting.total) เรื่องรอคุณ" : "การแจ้งเตือน")
            } else if session.ready {
                Button("เข้าสู่ระบบ") { Router.shared.signIn() }.buttonStyle(.line)
            }
        }
    }
}
