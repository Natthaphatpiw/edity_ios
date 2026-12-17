import SwiftUI

/// The floating white capsule with five places: the current one a black capsule with its name.
struct TabBar: View {
    /// handed in, so the bar is drawn again even while it is sliding in
    let place: Place
    @State private var router = Router.shared
    @State private var waiting = Waiting.shared
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Place.allCases) { p in
                let on = p == place
                Button { Haptic.pick(); router.pick(p) } label: {
                    HStack(spacing: 8) {
                        if p == .edity { Image(.starSmall).resizable().scaledToFit().frame(width: on ? 30 : 40, height: on ? 30 : 40) } else { Duo(p.icon, 22, onInk: on) }
                        if on { Text(p.title).font(.fixed(15, .semibold)).foregroundStyle(.white).fixedSize() }
                    }
                    .padding(.horizontal, on ? 18 : 0).frame(minWidth: 52).frame(height: 52)
                    .background { if on { Capsule().fill(.ink).matchedGeometryEffect(id: "pill", in: pill) } else { Circle().fill(.white).shadow(color: Color(hex: 0x1e2a3c, 0.08), radius: 2.5, y: 1) } }
                    .overlay(alignment: .topTrailing) { if p == .chats, waiting.orders > 0 { Count(waiting.orders, onIcon: true).offset(x: 4, y: -4) } }
                    .contentShape(.capsule)
                }
                .buttonStyle(Press())
                .accessibilityLabel(p == .edity ? "น้อง Edity ตัดคลิป" : p.title)
                .accessibilityValue(p == .chats && waiting.orders > 0 ? "มี \(waiting.orders) เรื่องรอคุณ" : "")
                .accessibilityAddTraits(on ? .isSelected : [])
                // the bar keeps its size, so a long press shows the name large
                .accessibilityShowsLargeContentViewer { if p == .edity { Image(.starSmall) } else { Duo(p.icon, 60) }; Text(p.title) }
            }
        }
        .padding(7)
        .background { Capsule().fill(Color(hex: 0xf8fafc)).overlay(Capsule().strokeBorder(.white, lineWidth: 1.5)).shadow(color: Color(hex: 0x1e2a3c, 0.22), radius: 16, y: 12) }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }
}

/// a red waiting count
struct Count: View {
    let n: Int
    /// on a picture that keeps its size the number stops early, or it would cover what it counts
    let onIcon: Bool
    @ScaledMetric(relativeTo: .caption) private var grown: CGFloat = 12
    private var size: CGFloat { min(grown, onIcon ? 13 : 20) }
    init(_ n: Int, onIcon: Bool = false) { self.n = n; self.onIcon = onIcon }
    var body: some View { Text(n > 9 ? "9+" : "\(n)").font(.fixed(size, .semibold)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 5).frame(minWidth: size + 8, minHeight: size + 8).background(.alert, in: .capsule).overlay(Capsule().strokeBorder(.white, lineWidth: 2).padding(-2)).accessibilityHidden(true) }
}
