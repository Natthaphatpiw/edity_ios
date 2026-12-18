import SwiftUI

extension ServiceCard {
    var reach: Double { creator.platforms.map(\.followers).max() ?? 0 }
}

/// One service in the directory: who makes it, what it is, and what a buyer compares.
struct ServiceTile: View {
    let service: ServiceCard
    var body: some View {
        Button { Router.shared.go(.service(service.id)) } label: {
            Card(spacing: 12) {
                HStack(spacing: 12) {
                    ServiceFace(service: service, size: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        PersonName(service.creator.name, verified: service.creator.verified, demo: service.creator.demo, promoted: service.boosted ?? false)
                        HStack(spacing: 10) { PlatformMarks(Array(service.platforms.prefix(4)), 16); if service.reach > 0 { Text("\(Fmt.count(service.reach)) ผู้ติดตาม").font(.app(.small)).foregroundStyle(.ink2) } }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text(service.title).font(.app(.body)).foregroundStyle(.ink).lineLimit(2).fillsRow()
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) { Rating(service.rating, service.reviewCount); answers; Spacer(minLength: 8); price }
                    HStack(alignment: .firstTextBaseline) { VStack(alignment: .leading, spacing: 2) { Rating(service.rating, service.reviewCount); answers }; Spacer(minLength: 8); price }
                    VStack(alignment: .leading, spacing: 2) { Rating(service.rating, service.reviewCount); answers; price }.frame(maxWidth: .infinity, alignment: .leading)
                }
                .fixedSize(horizontal: false, vertical: true).monospacedDigit().plate()
            }
            .multilineTextAlignment(.leading)
        }
        .buttonStyle(Press())
        .contextMenu { Button("ดูโปรไฟล์ \(service.creator.name)", systemImage: "person") { Router.shared.go(.creator(service.creator.handle)) } }
    }

    @ViewBuilder private var answers: some View {
        if service.creator.responseHours > 0 { Text("ตอบใน \(Int(service.creator.responseHours)) ชม.").font(.app(.small)).foregroundStyle(.ink2).lineLimit(1) }
    }
    private var price: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("เริ่มต้น").font(.app(.small)).foregroundStyle(.ink2)
            Text(Fmt.baht(service.startingPrice)).oneLine().font(.app(.heading, .semibold)).foregroundStyle(.ink)
        }
        .lineLimit(1)
    }
}

/// a real cover shows as a thumbnail; without one, and for samples, the creator's face leads
struct ServiceFace: View {
    let service: ServiceCard
    var size: CGFloat = 52
    var body: some View {
        if service.creator.demo || service.cover.isEmpty { Avatar(service.creator.name, image: service.creator.avatar, size: size) }
        else { Picture(service.cover).frame(width: size, height: size).clipShape(.rect(cornerRadius: 16, style: .continuous)).accessibilityHidden(true) }
    }
}

/// The same facts as one line of a short list, for a page that is already about someone.
struct ServiceRow: View {
    let service: ServiceCard
    /// the person is already named on this page
    var named = true
    var body: some View {
        Button { Router.shared.go(.service(service.id)) } label: {
            HStack(alignment: .top, spacing: 14) {
                ServiceFace(service: service)
                VStack(alignment: .leading, spacing: 4) {
                    Text(service.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    if named { PersonName(service.creator.name, verified: service.creator.verified, demo: service.creator.demo, step: .label) }
                    HStack(spacing: 10) { PlatformMarks(Array(service.platforms.prefix(4)), 15); Rating(service.rating, service.reviewCount) }
                    HStack(alignment: .firstTextBaseline, spacing: 6) { Text("เริ่มต้น").font(.app(.small)).foregroundStyle(.ink2); Text(Fmt.baht(service.startingPrice)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 12).contentShape(.rect)
        }
        .buttonStyle(RowPress())
    }
}
