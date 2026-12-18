import SwiftUI

/// Covers side by side, two on a phone, as many as fit on a wide page. At the accessibility sizes one to a row, so that a name can be read.
struct TileGrid<Content: View>: View {
    var gap: CGFloat = 12
    var row: CGFloat = 20
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.widePage) private var wide
    nonisolated private static func smallest(big: Bool, wide: Bool) -> CGFloat { big ? 300 : wide ? 180 : 140 }
    /// how many stand in a row of a wide page this wide, for what is put between two rows
    nonisolated static func across(_ width: CGFloat, big: Bool) -> Int { max(1, Int((width + 12) / (smallest(big: big, wide: true) + 12))) }
    init(gap: CGFloat = 12, row: CGFloat = 20, @ViewBuilder content: () -> Content) { self.gap = gap; self.row = row; self.content = content() }
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: Self.smallest(big: type.isAccessibilitySize, wide: wide)), spacing: gap, alignment: .topLeading)], alignment: .leading, spacing: row) { content }.scrollTargetLayout()
    }
}

extension View {
    /// a tall cover keeps to a part of the row when it has one to itself
    func tileCover(_ type: DynamicTypeSize) -> some View { frame(maxWidth: type.isAccessibilitySize ? 200 : .infinity, alignment: .leading) }
}

extension ClipTemplate {
    /// made by Edity under the name of a sample creator (`cr_…`); what a person publishes carries their account (`usr_…`)
    var isSample: Bool { source == .community && !author.id.hasPrefix("usr_") }
}

/// A template's cover with its name, length and price. One frame for every ratio, so a row keeps one edge.
struct TemplateTile: View {
    let template: ClipTemplate
    var owned = false
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        let big = type.isAccessibilitySize
        Button { Router.shared.go(.template(template.id)) } label: {
            VStack(alignment: .leading, spacing: 3) {
                Picture(template.cover).aspectRatio(9 / 16, contentMode: .fit).opacity(template.removed ? 0.6 : 1).background(template.removed ? .white : .ink).clipShape(.rect(cornerRadius: 18, style: .continuous)).tileCover(type).padding(.bottom, 5)
                Text(template.title).font(.app(.label, .medium)).foregroundStyle(.ink).lineLimit(big ? 3 : 1)
                Beside(spacing: 6) {
                    Text("\(Int(template.slotCount)) ช่อง \(Int(template.duration.rounded())) วินาที").lineLimit(big ? 2 : 1)
                    if !big { Spacer(minLength: 0) }
                    if !template.removed { Text(price).foregroundStyle(template.price > 0 ? .ink : .ink2).fixedSize(horizontal: !big, vertical: true) }
                }
                .font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                if template.author.handle != "edity" { Beside(spacing: 6) { Text("@\(template.author.handle)").font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(big ? 2 : 1); if template.isSample { SampleTag() } } }
                if template.removed { RemovedTag().padding(.top, 3) }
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
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        Button { Router.shared.go(.job(job.id)) } label: {
            Beside(alignment: .top, spacing: 14) {
                Avatar(job.brandName)
                VStack(alignment: .leading, spacing: 2) {
                    Text(job.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(type.isAccessibilitySize ? 4 : 2)
                    Text("\(job.brandName) ส่งงาน \(Fmt.thai(job.due))").font(.app(.small)).foregroundStyle(.ink2).lineLimit(type.isAccessibilitySize ? 4 : 1)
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
    @State private var rings = 0
    var body: some View {
        HStack(spacing: 8) {
            if let u = session.user {
                Button { Router.shared.go(.credits) } label: { Text(type.isAccessibilitySize && creditLabel(u).hasSuffix("เครดิต") ? Fmt.number(u.credits) : creditLabel(u)).font(.app(.small, .medium)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(.ink).padding(.horizontal, 18).frame(minHeight: 48).background(.white.opacity(0.72), in: .capsule).overlay(Capsule().strokeBorder(.white, lineWidth: 1)) }.buttonStyle(Press()).accessibilityLabel(creditLabel(u))
                Button { Router.shared.sheet = .waiting } label: {
                    Duo(.bell, 22)
                        .keyframeAnimator(initialValue: 0.0, trigger: rings) { $0.rotationEffect(.degrees($1), anchor: .top) } keyframes: { _ in CubicKeyframe(16, duration: 0.11); CubicKeyframe(-12, duration: 0.15); CubicKeyframe(0, duration: 0.16) }
                        .frame(width: 48, height: 48).background(.white, in: .circle).lift()
                        .overlay(alignment: .topTrailing) { Count(waiting.total, onIcon: true, known: waiting.known).offset(x: 3, y: -3) }
                }
                    .onRise(of: waiting.total, known: waiting.known) { rings += 1 }
                    .buttonStyle(Press()).accessibilityLabel(waiting.total > 0 ? "การแจ้งเตือน มี \(waiting.total) เรื่องรอคุณ" : "การแจ้งเตือน")
            } else if session.ready {
                Button("เข้าสู่ระบบ") { Router.shared.signIn() }.buttonStyle(.line)
            }
        }
    }
}
