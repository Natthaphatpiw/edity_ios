import SwiftUI

/// The structured part of a brief as a list of facts; nothing when the brand only wrote prose.
struct BriefFacts: View {
    let brief: StructuredBrief
    var evergreen = false
    var threeHooks = false

    var body: some View {
        if !brief.isEmpty || evergreen || threeHooks {
            VStack(alignment: .leading, spacing: 14) {
                if !brief.product.isEmpty { fact("สินค้า", brief.product) }
                if !brief.sellingPoints.isEmpty { fact("ต้องพูดถึง") { Points(brief.sellingPoints) } }
                if !brief.mustShow.isEmpty { fact("ต้องเห็นในคลิป", brief.mustShow) }
                if !brief.bannedClaims.isEmpty { fact("ห้ามพูดหรือเขียน") { Points(brief.bannedClaims, strong: true) } }
                if brief.lengthSec > 0 { fact("ความยาว", "ประมาณ \(brief.lengthSec) วินาที") }
                if threeHooks { fact("ช่วงเปิดคลิป", Wish.threeHooksSub) }
                if evergreen { fact("อายุคลิป", Wish.evergreenSub) }
                if !brief.extra.isEmpty { fact("เพิ่มเติม", brief.extra) }
            }
        }
    }

    private func fact(_ name: String, _ text: String) -> some View { fact(name) { Text(text).font(.app(.body)).foregroundStyle(.ink) } }
    private func fact(_ name: String, @ViewBuilder _ value: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 3) { Text(name).font(.app(.small)).foregroundStyle(.ink2); value() }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// a plain list of sentences with the house dash
struct Points: View {
    let items: [String]
    var strong = false
    var step = TypeStep.body
    init(_ items: [String], strong: Bool = false, step: TypeStep = .body) { self.items = items; self.strong = strong; self.step = step }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, t in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Capsule().fill(.n400).frame(width: 10, height: 2).offset(y: -4).accessibilityHidden(true)
                    Text(t).font(.app(step, strong ? .medium : .regular)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
