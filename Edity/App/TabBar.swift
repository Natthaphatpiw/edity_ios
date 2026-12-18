import SwiftUI

/// The floating white capsule with five places: the current one a black capsule with its name. At the foot of a phone's screen;
/// `upright` at the left of a wide window.
struct TabBar: View {
    /// handed in, so the bar is drawn again even while it is sliding in
    let place: Place
    var upright = false
    @State private var router = Router.shared
    @State private var waiting = Waiting.shared
    @Namespace private var pill

    var body: some View {
        (upright ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))) {
            ForEach(Place.allCases) { p in
                let on = p == place
                Button { Haptic.pick(); router.pick(p) } label: {
                    (upright ? AnyLayout(VStackLayout(spacing: 2)) : AnyLayout(HStackLayout(spacing: 8))) {
                        if p == .edity { Image(.starSmall).resizable().scaledToFit().frame(width: on ? 30 : 40, height: on ? 30 : 40) } else { Duo(p.icon, 22, onInk: on) }
                        if on { Text(p.title).font(.fixed(upright ? 12 : 15, .semibold)).foregroundStyle(.white).fixedSize() }
                    }
                    .padding(.horizontal, on && !upright ? 18 : 0).frame(minWidth: upright ? 58 : 52).frame(height: on && upright ? 72 : 52)
                    .background { if on { Capsule().fill(.ink).matchedGeometryEffect(id: "pill", in: pill) } else { Circle().fill(.white).shadow(color: Color(hex: 0x1e2a3c, 0.08), radius: 2.5, y: 1) } }
                    .overlay(alignment: .topTrailing) { if p == .chats { Count(waiting.orders, onIcon: true, known: waiting.known).offset(x: 4, y: -4) } }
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

/// A red waiting count; nothing when there is none. It jumps once when the number went up, not when it was read for the first time.
struct Count: View {
    let n: Int
    /// on a picture that keeps its size the number stops early, or it would cover what it counts
    let onIcon: Bool
    /// false until the number was read
    let known: Bool
    @State private var ups = 0
    @ScaledMetric(relativeTo: .caption) private var grown: CGFloat = 12
    private var size: CGFloat { min(grown, onIcon ? 13 : 20) }
    init(_ n: Int, onIcon: Bool = false, known: Bool = true) { self.n = n; self.onIcon = onIcon; self.known = known }
    var body: some View {
        ZStack { if n > 0 { face } }
            .keyframeAnimator(initialValue: 1.0, trigger: ups) { $0.scaleEffect($1) } keyframes: { _ in CubicKeyframe(1.25, duration: 0.13); CubicKeyframe(1, duration: 0.13) }
            .onRise(of: n, known: known) { ups += 1 }
    }
    private var face: some View { Text(n > 9 ? "9+" : "\(n)").font(.fixed(size, .semibold)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 5).frame(minWidth: size + 8, minHeight: size + 8).background(.alert, in: .capsule).overlay(Capsule().strokeBorder(.white, lineWidth: 2).padding(-2)).accessibilityHidden(true) }
}

extension View {
    /// the number was known and is higher now; nothing for someone who asked for less motion
    func onRise(of n: Int, known: Bool, _ run: @escaping () -> Void) -> some View {
        onChange(of: known ? n : nil) { was, now in if let was, let now, now > was, !Motion.less { run() } }
    }
}
