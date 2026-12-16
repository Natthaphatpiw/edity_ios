import SwiftUI

/// The short page behind "วิธีใช้และราคา": what it is, the steps in order, today's prices from the server, and where to begin.
struct AboutScreen<Prices: View, Bottom: View>: View {
    let title: String, headline: String, lead: String, how: String
    let steps: [(String, String)]
    @ViewBuilder var prices: (PaymentCatalog) -> Prices
    @ViewBuilder var bottom: Bottom
    @State private var catalog = Loader<PaymentCatalog> { try await API.get("/v1/payments/catalog") }

    var body: some View {
        Screen(title, refresh: { await catalog.load() }) {
            VStack(alignment: .leading, spacing: 6) {
                Text(headline).font(.app(.hero, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text(lead).font(.app(.body)).foregroundStyle(.n700)
            }
            .padding(.horizontal, 4).padding(.bottom, 6)
            Card(spacing: 0) {
                CardHead(how).padding(.bottom, 12)
                ForEach(steps.indices, id: \.self) { i in
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 0) {
                            Text("\(i + 1)").font(.app(.small, .semibold)).monospacedDigit().foregroundStyle(.skyInk).frame(width: 30, height: 30).background(.noteSky, in: .circle)
                            if i < steps.count - 1 { Rectangle().fill(.n200).frame(width: 2).frame(maxHeight: .infinity) }
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(steps[i].0).font(.app(.body, .medium)).foregroundStyle(.ink)
                            Text(steps[i].1).font(.app(.small)).foregroundStyle(.ink2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 3).padding(.bottom, i < steps.count - 1 ? 18 : 0)
                    }
                    .fixedSize(horizontal: false, vertical: true).accessibilityElement(children: .combine)
                }
            }
            CardHead("ราคา", sub: "เริ่มได้โดยไม่ต้องสมัครแพ็กเกจ").padding(.horizontal, 4).padding(.top, 8)
            Load(catalog) { prices($0) } skeleton: { Bone(height: 240, radius: Metrics.cardRadius) }
        } bottom: { bottom }
    }
}

/// one thing that can be bought: what it is, what is in it, its price; a tap shows more
struct PriceRow: View {
    let name: String, price: String
    var per: String?
    let what: String
    let open: () -> Void
    init(name: String, price: String, per: String? = nil, what: String, open: @escaping () -> Void) { self.name = name; self.price = price; self.per = per; self.what = what; self.open = open }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(name).font(.app(.body, .medium)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Text(price).font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink)
                    if let per { Text(per).font(.app(.small)).foregroundStyle(.ink2) }
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.n400).accessibilityHidden(true)
                }
                Text(what).font(.app(.small)).foregroundStyle(.ink2).padding(.trailing, 24)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 14).contentShape(.rect)
        }
        .buttonStyle(RowPress())
    }
}
