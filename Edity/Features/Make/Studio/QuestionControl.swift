import SwiftUI

/// The right control for a question: a scale with named parts, chips, pictures or boxes, and one's own words beside them.
struct QuestionControl: View {
    let q: CutQuestions
    let one: ClarifyQuestion
    @State private var writing = false
    @FocusState private var typing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if one.inputType == .slider, let s = one.slider { ScalePick(scale: s, value: Binding { q.level(one) } set: { q.set(one, $0) }) } else {
                let offered = q.offered(one), picks = q.answer(one)?.picks ?? []
                if one.inputType == .multi {
                    ChipWrap { ForEach(offered) { o in Chip(withoutPictographs(o.label), on: picks.contains(o.id)) { q.flip(one, o.id) } } }
                } else if offered.contains(where: { $0.preview != nil || $0.previews != nil }) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) { ForEach(offered) { o in PictureOption(option: o, picture: q.preview(one, o), on: picks.contains(o.id)) { q.pick(one, o.id) } } }
                } else {
                    ForEach(offered) { o in OptionBox(title: withoutPictographs(o.label), text: o.desc.isEmpty ? nil : withoutPictographs(o.desc), foot: o.recommended ? "แนะนำ" : nil, on: picks.contains(o.id)) { writing = false; q.pick(one, o.id) } }
                }
                own
            }
        }
    }

    private var multi: Bool { one.inputType == .multi }
    @ViewBuilder private var own: some View {
        if writing || q.isOwn(one) || !(q.typed[one.id] ?? "").isEmpty {
            TextInput(multi ? "ระบุเพิ่มเติมสำหรับข้อนี้" : "กำหนดคำตอบเอง", text: Binding { q.typed[one.id] ?? "" } set: { q.typed[one.id] = $0; if !multi, !$0.trimmingCharacters(in: .whitespaces).isEmpty, !q.isOwn(one) { q.pick(one, CutQuestions.own) } },
                      prompt: multi ? "พิมพ์สิ่งที่อยากเน้นเพิ่มในข้อนี้ได้เลย" : "พิมพ์ความต้องการของคุณสำหรับข้อนี้ เช่น วางมุมขวาบนตอนพูดถึงผิวดี", lines: 1...4)
                .focused($typing)
        } else {
            TextLink(multi ? "พิมพ์เพิ่มเติมเอง" : "อื่น ๆ / พิมพ์คำตอบเอง") { writing = true; if !multi { q.pick(one, CutQuestions.own) }; typing = true }
        }
    }
}

/// a range whose parts have names; a press on a name jumps there
private struct ScalePick: View {
    let scale: ClarifySliderConfig
    @Binding var value: Double

    var body: some View {
        let zone = scale.zone(value)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(withoutPictographs(zone?.label ?? "")).font(.app(.body, .medium)).foregroundStyle(.ink)
                if zone?.recommended == true { Tag("แนะนำ", .sky) }
                Spacer(minLength: 8)
                Text(scale.text(value)).font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink).contentTransition(.numericText())
            }
            Slider(value: $value, in: scale.min...max(scale.max, scale.min + 1), step: scale.step > 0 ? scale.step : 1).tint(.ink)
                .accessibilityValue("\(scale.text(value)) \(withoutPictographs(zone?.label ?? ""))")
            ChipWrap {
                ForEach(Array(scale.zones.enumerated()), id: \.offset) { i, z in
                    Chip("\(scale.text(scale.anchor(i))) \(withoutPictographs(z.label))", on: z == zone) { withAnimation(.move) { value = scale.anchor(i) } }
                }
            }
            if let zone, !zone.desc.isEmpty {
                Text("\(Text("ช่วง \(zone.min == zone.max ? scale.text(zone.min) : "\(Int(zone.min))–\(scale.text(zone.max))") (\(withoutPictographs(zone.label))): ").fontWeight(.medium))\(withoutPictographs(zone.desc))").font(.app(.small)).foregroundStyle(.ink2)
                    .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: .rect(cornerRadius: 16, style: .continuous))
            }
        }
    }
}

private struct PictureOption: View {
    let option: ClarifyOption
    let picture: String?
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button { Haptic.pick(); action() } label: {
            VStack(alignment: .leading, spacing: 0) {
                Color(.n200).aspectRatio(1, contentMode: .fit).overlay { if let picture, !picture.isEmpty { Picture(picture, fit: .fit) } else { Image(systemName: "nosign").font(.system(size: 26)).foregroundStyle(.n400) } }
                VStack(alignment: .leading, spacing: 2) {
                    Text(withoutPictographs(option.label)).font(.app(.small, .medium)).foregroundStyle(.ink)
                    if option.recommended { Text("แนะนำ").font(.app(.tiny, .medium)).foregroundStyle(.skyDeep) }
                    if !option.desc.isEmpty { Text(withoutPictographs(option.desc)).font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(2) }
                }
                .multilineTextAlignment(.leading).padding(12).frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(.white).clipShape(.rect(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Color.ink : .n200, lineWidth: 1.5) }
            .overlay(alignment: .topTrailing) { if on { Tick().padding(9) } }
        }
        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }
}
