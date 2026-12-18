import SwiftUI

/// The first screen of a wide window: a box for the clips to cut on the left, what is next with น้อง Edity standing behind it on the right.
struct HomeDesk<Next: View>: View {
    @ViewBuilder var next: Next
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        HomePair {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("วันนี้ตัดคลิปอะไรดี").font(.app(.hero, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    Text("ใส่คลิปแล้วกดตัด หรือเลือกเครื่องมือด้านล่าง").font(.app(.body)).foregroundStyle(.n700)
                }
                .padding(.leading, 8).padding(.top, 14)
                Card(spacing: 14) {
                    ClipsPart(answers: false).frame(maxHeight: .infinity, alignment: .top)
                    HStack(spacing: 10) {
                        Button("ตัดตามต้นแบบ") { Router.shared.openStudio(.init(mode: .reference)) }.buttonStyle(.inkLarge)
                        Button("ให้ Edity คิดให้") { Router.shared.openStudio(.init(mode: .brief)) }.buttonStyle(.lineLarge)
                    }
                }
            }
            VStack(spacing: 0) {
                // her feet stand behind the card
                if !type.isAccessibilitySize { Image(.star).resizable().scaledToFit().frame(width: 148).padding(.bottom, -12).frame(maxWidth: .infinity, alignment: .trailing).accessibilityHidden(true) }
                next
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}

/// Two parts of the home screen beside each other, as tall as the taller one; the second keeps the width of a phone's card.
/// Under each other when the reader's text needs more room than there is.
struct HomePair<Content: View>: View {
    @ViewBuilder var content: Content
    @ScaledMetric(relativeTo: .body) private var grown: CGFloat = 290
    var body: some View { Beside(least: max(290, grown)) { content } }

    private struct Beside: Layout {
        let least: CGFloat
        var gap: CGFloat = 18

        /// the width of the second part, nil where both take the whole width
        private func side(_ width: CGFloat) -> CGFloat? { width - gap < least * 2.3 ? nil : min(max(356, least), max(least, width * 0.335)) }

        private func heights(_ width: CGFloat, _ parts: Subviews) -> [CGFloat] {
            let s = side(width)
            return parts.enumerated().map { i, p in p.sizeThatFits(.init(width: s.map { i == 0 ? width - gap - $0 : $0 } ?? width, height: nil)).height }
        }
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            let width = proposal.replacingUnspecifiedDimensions(by: .init(width: 1000, height: 0)).width, h = heights(width, subviews)
            return CGSize(width: width, height: side(width) == nil ? h.reduce(0, +) + gap * CGFloat(max(0, h.count - 1)) : h.max() ?? 0)
        }
        func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
            let h = heights(b.width, subviews)
            var x = b.minX, y = b.minY
            for (i, p) in subviews.enumerated() {
                if let s = side(b.width) {
                    let w = i == 0 ? b.width - gap - s : s
                    p.place(at: CGPoint(x: x, y: b.minY), proposal: .init(width: w, height: b.height)); x += w + gap
                } else { p.place(at: CGPoint(x: b.minX, y: y), proposal: .init(width: b.width, height: h[i])); y += h[i] + gap }
            }
        }
    }
}
