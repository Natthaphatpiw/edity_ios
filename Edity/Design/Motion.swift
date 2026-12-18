import SwiftUI

// Everything that moves asks here first. With "Reduce Motion" on, a thing that would slide or sink is simply there.

enum Motion { static var less: Bool { UIAccessibility.isReduceMotionEnabled } }

extension Animation {
    /// the one movement of the interface: a picked thing slides, a sheet settles
    static var move: Animation { Motion.less ? .linear(duration: 0) : .snappy(duration: 0.24) }
}

extension AnyTransition {
    /// comes in from an edge; only fades for a person who asked for less motion
    static func slides(from edge: Edge) -> AnyTransition { Motion.less ? .opacity : .move(edge: edge).combined(with: .opacity) }
}

extension View {
    /// the answer to a finger: the pressed thing gives way a little, or dims where nothing may move
    func sinks(_ pressed: Bool, to size: CGFloat = 0.96) -> some View { modifier(Sinks(pressed: pressed, size: size)) }
}

private struct Sinks: ViewModifier {
    let pressed: Bool
    let size: CGFloat
    @Environment(\.accessibilityReduceMotion) private var still
    func body(content: Content) -> some View {
        content.scaleEffect(pressed && !still ? size : 1).opacity(pressed && still ? 0.7 : 1).animation(.easeOut(duration: 0.12), value: pressed)
    }
}
