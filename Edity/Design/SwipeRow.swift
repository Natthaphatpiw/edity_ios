import SwiftUI

// Swipe a row to the left for what can be done with it. SwiftUI does this outside a `List` only from iOS 27, and our lists are
// cards in a `ScrollView`, so this is our own. Every command here also stands in the row's menu.

struct SwipeAction: Identifiable {
    enum Tone { case plain, good, danger }
    let title: String, symbol: String
    var tone = Tone.plain
    let run: () -> Void
    var id: String { title }
    init(_ title: String, _ symbol: String, _ tone: Tone = .plain, run: @escaping () -> Void) { self.title = title; self.symbol = symbol; self.tone = tone; self.run = run }
}

extension View {
    /// `tall` puts the buttons under each other, for a tile that is higher than wide
    @ViewBuilder func swipes(_ actions: [SwipeAction], tall: Bool = false) -> some View { if actions.isEmpty { self } else { modifier(SwipeRow(actions: actions, tall: tall)) } }
}

/// The numbers of a swipe, apart from the finger.
struct SwipeMath {
    /// how far the row goes to show its buttons
    let width: CGFloat

    /// only a move that is clearly sideways, and only to the left while the row is shut: up and down belongs to the page, to the right to going back
    static func begins(_ v: CGPoint, open: Bool) -> Bool { abs(v.x) > abs(v.y) * 1.4 && (open || v.x < 0) }
    /// where the row stands for a finger that moved so far; past the buttons it follows ever less
    func place(from start: CGFloat, moved: CGFloat) -> CGFloat {
        let x = start - moved
        return x <= 0 ? 0 : x <= width ? x : width + (x - width) * 0.2
    }
    /// whether it stays open: past the middle, or thrown to the left
    func opens(at x: CGFloat, speed: CGFloat) -> Bool { abs(speed) > 300 ? speed < 0 && x > 8 : x > width / 2 }
}

/// one row open at a time, in the whole app
@MainActor @Observable
final class OpenRow {
    static let shared = OpenRow()
    var id: UUID?
    static func close() { if shared.id != nil { withAnimation(.move) { shared.id = nil } } }
}

private struct SwipeRow: ViewModifier {
    let actions: [SwipeAction]
    let tall: Bool
    @State private var id = UUID()
    @State private var x: CGFloat = 0
    @State private var start: CGFloat = 0
    @State private var row = OpenRow.shared
    @ScaledMetric(relativeTo: .caption) private var button: CGFloat = 76
    @Environment(\.inCard) private var inCard

    private var math: SwipeMath { SwipeMath(width: tall ? min(button, 110) + 8 : (min(button, 110) + 8) * CGFloat(actions.count)) }

    func body(content: Content) -> some View {
        let width = math.width
        content
            .offset(x: -x)
            // while it is open a tap on the row only shuts it
            .overlay { if row.id == id { Color.clear.contentShape(.rect).onTapGesture { OpenRow.close() }.accessibilityHidden(true).padding(.trailing, width) } }
            .overlay(alignment: .trailing) { if x > 0 { buttons.frame(width: width).offset(x: width - x) } }
            .clipShape(Sides(cut: x > 0 ? (tall ? 0 : Metrics.gutter) : 60))
            .gesture(SidePan(open: row.id == id) { moved, speed, ended in
                if row.id != id, !ended { OpenRow.close() }
                let to = math.place(from: start, moved: moved)
                guard ended else { x = to; return }
                let opens = math.opens(at: to, speed: speed)
                withAnimation(.move) { x = opens ? width : 0; row.id = opens ? id : row.id == id ? nil : row.id }
                start = opens ? width : 0
            })
            .onChange(of: row.id) { _, now in if now != id, x > 0 || start > 0 { start = 0; withAnimation(.move) { x = 0 } } }
            .onDisappear { if row.id == id { row.id = nil } }
            .accessibilityActions { ForEach(actions) { a in Button(a.title) { a.run() } } }
    }

    private var buttons: some View {
        let all = tall ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        return all {
            ForEach(actions) { a in
                Button { OpenRow.close(); a.run() } label: {
                    VStack(spacing: 4) {
                        Image(systemName: a.symbol).font(.system(size: 17, weight: .semibold))
                        Text(a.title).font(.app(.tiny, .medium)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                    }
                    .padding(.horizontal, 4).frame(maxWidth: .infinity, minHeight: Metrics.touch, maxHeight: .infinity)
                    .foregroundStyle(a.tone == .danger ? .white : a.tone == .good ? .good : .ink)
                    .background(a.tone == .danger ? Color.alert : a.tone == .good ? .goodTint : inCard ? .n100 : .white, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous))
                }
                .buttonStyle(Press())
            }
        }
        .padding(.leading, 8).padding(.vertical, 6)
    }
}

/// Cuts the row while it is moved, and only then: a row at the edge of the screen, a tile at its own side, where another one stands.
private struct Sides: Shape {
    let cut: CGFloat
    func path(in r: CGRect) -> Path { Path(r.insetBy(dx: -cut, dy: -60)) }
}

/// A pan of UIKit, which can say before it begins that this move is not for it.
private struct SidePan: UIGestureRecognizerRepresentable {
    let open: Bool
    let moved: (_ x: CGFloat, _ speed: CGFloat, _ ended: Bool) -> Void

    final class Judge: NSObject, UIGestureRecognizerDelegate {
        var open = false
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { (g as? UIPanGestureRecognizer).map { SwipeMath.begins($0.velocity(in: $0.view), open: open) } ?? false }
        /// the page waits a moment for the answer above; on an open row the swipe back waits as well
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool { other is UIPanGestureRecognizer && (open || other.view is UIScrollView) }
    }
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Judge { Judge() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer { let p = UIPanGestureRecognizer(); p.delegate = context.coordinator; p.maximumNumberOfTouches = 1; context.coordinator.open = open; return p }
    func updateUIGestureRecognizer(_ p: UIPanGestureRecognizer, context: Context) { context.coordinator.open = open }
    func handleUIGestureRecognizerAction(_ p: UIPanGestureRecognizer, context: Context) {
        let x = p.translation(in: p.view).x, speed = p.velocity(in: p.view).x
        switch p.state {
        case .began, .changed: moved(x, speed, false)
        case .ended: moved(x, speed, true)
        case .cancelled, .failed: moved(0, 0, true)
        default: break
        }
    }
}
