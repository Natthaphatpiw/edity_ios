import SwiftUI

/// One creator in a list for employers: who they are, the channel that matters most, what they charge. The star keeps them.
struct CreatorListRow: View {
    let creator: CreatorCard
    private var about: String { (creator.categories.prefix(2).map { Labels.marketCategories[$0] } + creator.styles.prefix(2).map { Labels.contentStyles[$0] }).joined(separator: ", ") }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Button { Router.shared.go(.creator(creator.handle)) } label: {
                HStack(alignment: .top, spacing: 14) {
                    Avatar(creator.name, image: creator.avatar, size: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        PersonName(creator.name, verified: creator.verified, demo: creator.demo, promoted: creator.boosted == true)
                        Text("@\(creator.handle)" + (creator.city.isEmpty ? "" : "  \(creator.city)")).foregroundStyle(.ink2).lineLimit(1)
                        Text(creator.tagline.isEmpty ? creator.bio : creator.tagline).foregroundStyle(.ink).lineLimit(2)
                        if !about.isEmpty { Text(about).foregroundStyle(.ink2).lineLimit(1) }
                        numbers.padding(.top, 4)
                    }
                    .font(.app(.small)).frame(maxWidth: .infinity, alignment: .leading)
                }
                .multilineTextAlignment(.leading).contentShape(.rect)
            }
            .buttonStyle(RowPress())
            SaveStar(creator: creator).padding(.trailing, -10).padding(.top, -8)
        }
        .padding(.vertical, 14)
    }

    @ViewBuilder private var numbers: some View {
        if let top = creator.platforms.top {
            Flow(spacing: 10) {
                HStack(spacing: 5) { PlatformMark(top.platform, 16); Text(Fmt.count(top.followers)).fontWeight(.semibold).foregroundStyle(.ink); Text("ผู้ติดตาม") }
                if top.avgViews > 0 { Text("ดูเฉลี่ย \(Fmt.count(top.avgViews))") }
                if creator.platforms.count > 1 { Text("อีก \(creator.platforms.count - 1) ช่องทาง") }
            }
            .foregroundStyle(.ink2).monospacedDigit()
        } else { Text("ยังไม่ได้ใส่ช่องทาง").foregroundStyle(.ink2) }
        Flow(spacing: 10) {
            Rating(creator.rating, creator.reviewCount)
            if let s = creator.score { Text("Edity Score \(Int(s))/100") }
            Text(Labels.availability[creator.availability])
        }
        .foregroundStyle(.ink2)
        if creator.rateFrom > 0 {
            HStack(alignment: .firstTextBaseline, spacing: 6) { Text("เริ่มต้น").foregroundStyle(.ink2); Text(Fmt.baht(creator.rateFrom)).oneLine().font(.app(.lead, .semibold)).foregroundStyle(.ink).monospacedDigit() }.padding(.top, 1)
        } else { Text("ยังไม่ระบุราคา").foregroundStyle(.ink2) }
    }
}

/// rows of one card on a phone, a card each on a wide page
struct CreatorListCard: View {
    let creators: [CreatorCard]
    @Environment(\.widePage) private var wide
    var body: some View {
        if wide { CardGrid { ForEach(creators) { c in Card(padding: 0) { CreatorListRow(creator: c).frame(maxHeight: .infinity, alignment: .top).padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) } } } }
        else { Card(padding: 0) { Rows(creators) { CreatorListRow(creator: $0) }.scrollTargetLayout().padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) } }
    }
}
