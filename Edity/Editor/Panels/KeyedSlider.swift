import SwiftUI

/// A value that can be keyframed. Without keys it belongs to the clip; with keys it shows the value under the playhead, and moving it writes a key there.
struct KeyedSlider: View {
    let model: EditorModel
    let clip: Clip
    let prop: String
    let label: String
    /// how it is called inside a sentence
    let name: String
    let range: ClosedRange<Double>
    var step = 0.01
    /// units of the slider per unit of the clip
    var scale = 1.0
    let shown: (Double) -> String
    @State private var held: Double?

    init(_ model: EditorModel, _ clip: Clip, _ prop: String, _ label: String, name: String, _ range: ClosedRange<Double>, step: Double = 0.01, scale: Double = 1, shown: @escaping (Double) -> String) {
        (self.model, self.clip, self.prop, self.label, self.name, self.range, self.step, self.scale, self.shown) = (model, clip, prop, label, name, range, step, scale, shown)
    }

    private var keyed: Bool { Keyframes.has(clip, prop) }
    /// a clip without keys does not follow the playhead
    private var now: Double { keyed ? clip.inner(model.time) : 0 }

    var body: some View {
        let on = keyed && Keyframes.key(clip, prop, at: now) != nil
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                EditSlider(label, (Keyframes.shown(clip, prop, at: now) ?? 0) * scale, range, step: step, shown: shown, began: {
                    // the moment a drag writes to is fixed when it starts, so it never leaves a trail of keys
                    if keyed { model.pause() }
                    held = clip.inner(model.time)
                    model.beginGesture()
                }, ended: {
                    held = nil
                    model.endGesture()
                }) { v in model.change(clip.id, live: held != nil) { $0 = Keyframes.write($0, at: held ?? $0.inner(model.time), [prop: v / scale]) } }
                Button {
                    Haptic.pick()
                    model.pause()
                    model.change(clip.id) { $0 = Keyframes.toggle($0, prop, at: $0.inner(model.time)) }
                } label: { Image(systemName: on ? "diamond.fill" : "diamond").font(.fixed(15, .medium)).foregroundStyle(keyed ? .skyDeep : .ink2).frame(width: 40, height: Metrics.touch).contentShape(.rect) }
                    .buttonStyle(Press()).accessibilityLabel(on ? "ลบคีย์เฟรม\(name)ที่หัวอ่าน" : "เพิ่มคีย์เฟรม\(name)ที่หัวอ่าน")
            }
            if keyed { KeySteps(model: model, clip: clip, prop: prop, name: name) }
        }
    }
}

/// Under a keyframed value: from key to key, how it moves between them, and dropping them all.
private struct KeySteps: View {
    let model: EditorModel
    let clip: Clip
    let prop: String, name: String
    /// the website's graph picker, in its order
    private static let groups: [(String, [(KeyEase, String)])] = [
        ("พื้นฐาน", [(.linear, "สม่ำเสมอ"), (.sineInOut, "นุ่มทั้งต้นและปลาย"), (.quadInOut, "ช้า เร็ว ช้า"), (.inOut, "ช้า เร็วมาก ช้า"), (.expoInOut, "นิ่ง พุ่ง นิ่ง")]),
        ("พุ่งแล้วค่อยหยุด", [(.sineOut, "ชะลอเบา ๆ"), (.quadOut, "ชะลอ"), (.out, "พุ่งแล้วชะลอ"), (.expoOut, "พุ่งแรงแล้วชะลอ")]),
        ("ออกตัวช้าแล้วเร่ง", [(.sineIn, "เร่งเบา ๆ"), (.quadIn, "เร่ง"), (.in, "เร่งแรง"), (.expoIn, "นิ่งแล้วพุ่ง")]),
        ("เด้ง", [(.backOut, "เลยเป้าแล้วเด้งกลับ"), (.backIn, "ถอยก่อนแล้วพุ่ง"), (.backInOut, "ถอย พุ่ง เด้งกลับ"), (.bounceOut, "กระดอนตอนถึง"), (.elasticOut, "สปริง")]),
    ]
    /// a curve drawn on the website is kept and shown; this app does not draw one yet
    private static let own = "กำหนดเอง"
    private static func label(_ e: KeyEase) -> String { e == .custom ? own : groups.flatMap(\.1).first { $0.0 == e }?.1 ?? "สม่ำเสมอ" }

    var body: some View {
        let lt = clip.inner(model.time), times = Keyframes.times(clip, [prop]), hidden = Keyframes.hidden(clip, prop)
        let before = times.last { $0 < lt - Keyframes.near }, after = times.first { $0 > lt + Keyframes.near }, ease = Keyframes.easeAt(clip, prop, at: lt)
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 2) {
                go("chevron.left", "ไปคีย์เฟรม\(name)ก่อนหน้า", before)
                Text("\(times.count) คีย์").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).fixedSize()
                go("chevron.right", "ไปคีย์เฟรม\(name)ถัดไป", after)
                Menu {
                    Picker("จังหวะ", selection: Binding { ease } set: { e in model.change(clip.id) { $0 = Keyframes.setEase($0, prop, at: lt, e) } }) {
                        if ease == .custom { Text(Self.own).tag(KeyEase.custom) }
                        ForEach(Self.groups, id: \.0) { g in Section(g.0) { ForEach(g.1, id: \.0) { Text($0.1).tag($0.0) } } }
                    }
                } label: {
                    Text(Self.label(ease)).font(.app(.small, .medium)).foregroundStyle(.ink).lineLimit(1).frame(maxWidth: .infinity, minHeight: 36).background(.white, in: .capsule).frame(minHeight: Metrics.touch)
                }
                .accessibilityLabel("จังหวะการเปลี่ยน\(name)จากคีย์นี้ไปคีย์ถัดไป")
                Button("ล้างคีย์") { model.change(clip.id) { $0 = Keyframes.clear($0, prop, at: lt) } }.font(.app(.small, .medium)).foregroundStyle(.bad).padding(.horizontal, 10).frame(minHeight: Metrics.touch).buttonStyle(Press())
            }
            if hidden > 0 { PanelHint("อีก \(hidden) คีย์อยู่ในช่วงที่ตัดออกไป ยังมีผลกับการเคลื่อนของส่วนที่เหลือ").padding(.horizontal, 10).padding(.bottom, 8) }
        }
        .background(.n100, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous))
    }

    private func go(_ symbol: String, _ label: String, _ t: Double?) -> some View {
        Button {
            model.pause()
            if let t { model.seek(clip.start + t) }
        } label: { Image(systemName: symbol).font(.fixed(14, .semibold)).foregroundStyle(.ink).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }
            .buttonStyle(Press()).disabled(t == nil).opacity(t == nil ? 0.35 : 1).accessibilityLabel(label)
    }
}
