import SwiftUI

/// Plain words that can be pressed, or a small symbol: the whole 44 points answer, not only the letters.
struct QuietButton: ButtonStyle {
    var colour: Color = .ink2
    var wide = false
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.app(.small, .medium)).foregroundStyle(colour).opacity(enabled ? 1 : 0.5)
            .frame(minWidth: Metrics.touch, maxWidth: wide ? .infinity : nil, minHeight: Metrics.touch).contentShape(.rect)
            .scaleEffect(configuration.isPressed ? 0.96 : 1).animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
