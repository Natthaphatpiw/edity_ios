import SwiftUI

/// A small count between a minus and a plus: people, rounds, days. Money is typed instead.
struct StepInput: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let unit: String
    var help: String?
    var error: String?
    @Environment(\.inCard) private var inCard
    init(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>, unit: String, help: String? = nil, error: String? = nil) { self.title = title; _value = value; self.range = range; self.unit = unit; self.help = help; self.error = error }

    var body: some View {
        Field(title, help: help, error: error) {
            HStack(spacing: 0) {
                button("minus", -1)
                Text("\(Fmt.number(value)) \(unit)").font(.app(.body, .medium)).monospacedDigit().foregroundStyle(.ink).lineLimit(1).minimumScaleFactor(0.7)
                    .contentTransition(Motion.less ? .identity : .numericText(value: value)).frame(maxWidth: .infinity)
                button("plus", 1)
            }
            .padding(4).frame(minHeight: 52)
            .background(inCard ? Color.n100 : .white, in: .rect(cornerRadius: Metrics.fieldRadius, style: .continuous))
            .accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityValue("\(Int(value)) \(unit)").accessibilityHint(error ?? "")
            .accessibilityAdjustableAction { step($0 == .increment ? 1 : -1) }
        }
    }

    private func step(_ by: Double) {
        let next = min(range.upperBound, max(range.lowerBound, value + by))
        if next != value { withAnimation(.move) { value = next } }
    }
    private func button(_ symbol: String, _ by: Double) -> some View {
        Button { step(by) } label: {
            Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).foregroundStyle(.ink).frame(width: 44, height: 44).background(inCard ? .white : Color.n100, in: .rect(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(Press()).buttonRepeatBehavior(.enabled)
        .disabled(by < 0 ? value <= range.lowerBound : value >= range.upperBound).opacity((by < 0 ? value <= range.lowerBound : value >= range.upperBound) ? 0.4 : 1)
    }
}
