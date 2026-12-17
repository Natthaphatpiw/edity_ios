import SwiftUI

/// A name with what is known about it: checked by Edity, a sample, someone who paid to be shown first.
struct PersonName: View {
    let name: String
    var verified = false
    var demo = false
    var promoted = false
    var step = TypeStep.body
    init(_ name: String, verified: Bool = false, demo: Bool = false, promoted: Bool = false, step: TypeStep = .body) { self.name = name; self.verified = verified; self.demo = demo; self.promoted = promoted; self.step = step }
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        // at the largest sizes the tag goes under the name, which keeps the whole line
        if type.isAccessibilitySize { VStack(alignment: .leading, spacing: 4) { HStack(spacing: 6) { who }; tag } } else { HStack(spacing: 6) { who; tag } }
    }

    @ViewBuilder private var who: some View {
        Text(name).font(.app(step, step == .body ? .medium : .semibold)).foregroundStyle(.ink).lineLimit(type.isAccessibilitySize ? 2 : 1)
        if verified { Duo(.shield, 16).accessibilityHidden(false).accessibilityLabel("ยืนยันตัวตนแล้ว") }
    }
    @ViewBuilder private var tag: some View { if demo { SampleTag() } else if promoted { Tag("โปรโมต") } }
}

/// Short facts in one line that wraps, parted by space alone. Empty ones are left out.
struct FactLine: View {
    let facts: [String]
    var step = TypeStep.small
    init(_ facts: String?..., step: TypeStep = .small) { self.facts = facts.compactMap { $0 }.filter { !$0.isEmpty }; self.step = step }
    init(_ facts: [String], step: TypeStep = .small) { self.facts = facts.filter { !$0.isEmpty }; self.step = step }
    var body: some View {
        Flow(spacing: 10) { ForEach(facts, id: \.self) { Text($0).monospacedDigit() } }.font(.app(step)).foregroundStyle(.ink2).accessibilityElement(children: .combine)
    }
}

/// the stars someone has, or that nobody has reviewed them yet
struct Rating: View {
    let value: Double
    let count: Double
    init(_ value: Double, _ count: Double) { self.value = value; self.count = count }
    var body: some View {
        if count > 0 {
            HStack(spacing: 4) {
                Image(systemName: "star.fill").font(.system(size: 12)).foregroundStyle(.star)
                Text(String(format: "%.1f", value)).font(.app(.small, .semibold)).foregroundStyle(.ink)
                Text("(\(Int(count)) รีวิว)").font(.app(.small)).foregroundStyle(.ink2)
            }
            .fixedSize()
            .monospacedDigit().accessibilityElement(children: .ignore).accessibilityLabel("\(String(format: "%.1f", value)) ดาว จาก \(Int(count)) รีวิว")
        } else { Text("ยังไม่มีรีวิว").font(.app(.small)).foregroundStyle(.ink2) }
    }
}

/// five stars, filled up to the rating
struct Stars: View {
    let value: Double
    var size: CGFloat = 14
    var body: some View {
        HStack(spacing: 2) { ForEach(1..<6, id: \.self) { i in Image(systemName: value >= Double(i) - 0.25 ? "star.fill" : value >= Double(i) - 0.75 ? "star.leadinghalf.filled" : "star").font(.system(size: size)).foregroundStyle(.star) } }
            .accessibilityElement(children: .ignore).accessibilityLabel("\(String(format: "%.1f", value)) จาก 5 ดาว")
    }
}
