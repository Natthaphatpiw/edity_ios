import SwiftUI

/// How a clip comes, goes and moves in between; the transition before it and the zoom on the beat.
struct AnimationTab: View {
    let model: EditorModel
    let clip: Clip

    var body: some View {
        PanelPart("ตอนเข้าและตอนออก") {
            AnimationPick(label: "เข้า", value: clip.animationIn, grouped: clip.isText) { a in model.change(clip.id) { $0.animationIn = a } }
            AnimationPick(label: "ออก", value: clip.animationOut, grouped: false) { a in model.change(clip.id) { $0.animationOut = a } }
        }
        PanelPart("ขยับระหว่างอยู่บนจอ") {
            MenuPick("แบบ", clip.motion?.type ?? .none, Labels.motionLabels.items.map { (LoopMotionType(rawValue: $0.id), $0.label) }) { v in model.change(clip.id) { $0.motion = v == .none ? nil : EditorCatalog.motion(v) } }
            if let m = clip.motion, m.type != .none {
                ClipSlider(model, clip, "แรง", m.amount, 0.05...1, shown: Shown.percent) { $0.motion?.amount = $1 }
                ClipSlider(model, clip, "รอบต่อวินาที", m.speed, 0.05...3, step: 0.05, shown: { String(format: "%.2f", $0) }) { $0.motion?.speed = $1 }
            }
        }
        if clip.isMedia {
            PanelPart("ทรานสิชันตอนเริ่มคลิป") {
                MenuPick("แบบ", clip.transition?.type ?? .none, Labels.transitionLabels.items.map { (TransitionType(rawValue: $0.id), $0.label) }) { v in
                    model.change(clip.id) { $0.transition = v == .none ? nil : ClipTransition(type: v, duration: $0.transition?.duration ?? 0.4) }
                }
                if let t = clip.transition { ClipSlider(model, clip, "ยาว", t.duration, 0.1...2, step: 0.05, shown: Shown.seconds) { $0.transition?.duration = $1 } }
            }
            ZoomKeys(model: model, clip: clip)
        }
    }
}

private struct AnimationPick: View {
    let label: String
    let value: ClipAnimation?
    /// words have many ways to come: by kind, not in one long menu
    let grouped: Bool
    let change: (ClipAnimation?) -> Void

    var body: some View {
        let now = value?.type ?? .none
        VStack(alignment: .leading, spacing: 8) {
            MenuPick(label, now, Labels.animationLabels.items.map { (AnimationType(rawValue: $0.id), $0.label) }, pick: pick)
            if let value, now != .none { NumberPick("ยาว", value.duration, 0.05...10, unit: "วิ") { change(ClipAnimation(type: now, duration: $0)) } }
            if grouped {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(EditorCatalog.animationGroups) { g in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(g.label).font(.app(.small, .medium)).foregroundStyle(.ink2)
                            ChipWrap { ForEach(g.items, id: \.self) { a in Chip(Labels.animationLabels[a], on: a == now) { pick(a) } } }
                        }
                    }
                }
            }
        }
    }

    private func pick(_ a: AnimationType) { change(a == .none ? nil : ClipAnimation(type: a, duration: value?.duration ?? ([.trackingIn, .wave, .letterPop].contains(a) ? 0.42 : 0.32))) }
}

/// Zoom keys: the picture eases from one to the next and holds before the first and after the last.
private struct ZoomKeys: View {
    let model: EditorModel
    let clip: Clip
    private var keys: [ZoomKey] { (clip.zoom ?? []).sorted { $0.t < $1.t } }

    var body: some View {
        PanelPart("ซูมตามจังหวะ (คีย์เฟรม)", action: "เพิ่มคีย์ที่หัวอ่าน", run: add) {
            if keys.isEmpty {
                PanelHint("วางหัวอ่านตรงจุดเริ่มซูมแล้วเพิ่มคีย์ จากนั้นเลื่อนไปจุดที่อยากให้ซูมสุดแล้วเพิ่มอีกคีย์ ภาพจะค่อย ๆ ขยายจากคีย์แรกไปคีย์ที่สอง")
            } else {
                Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                    GridRow { ForEach(["วินาทีที่", "ซูม (เท่า)", "จุดเน้น X%", "จุดเน้น Y%"], id: \.self) { Text($0).font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(1).minimumScaleFactor(0.8) }; Color.clear.frame(width: 44, height: 1) }
                    ForEach(Array(keys.enumerated()), id: \.offset) { i, k in
                        GridRow {
                            NumberPick("วินาทีที่", k.t, 0...clip.duration, bare: true) { v in edit(i) { $0.t = v } }
                            NumberPick("ซูม (เท่า)", k.scale, 1...4, bare: true) { v in edit(i) { $0.scale = v } }
                            NumberPick("จุดเน้น X%", k.x * 100, 0...100, bare: true) { v in edit(i) { $0.x = v / 100 } }
                            NumberPick("จุดเน้น Y%", k.y * 100, 0...100, bare: true) { v in edit(i) { $0.y = v / 100 } }
                            Button { var n = keys; n.remove(at: i); write(n) } label: { Image(systemName: "trash").font(.fixed(15)).foregroundStyle(.bad).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลบคีย์ซูมที่ \(String(format: "%.1f", k.t)) วินาที")
                        }
                    }
                }
                Button("ลบซูมทั้งหมด") { write([]) }.font(.app(.small, .medium)).foregroundStyle(.bad).frame(minHeight: Metrics.touch).buttonStyle(Press())
            }
        }
    }

    private func write(_ list: [ZoomKey]) { model.change(clip.id) { $0.zoom = list.isEmpty ? nil : list.sorted { $0.t < $1.t } } }
    private func edit(_ i: Int, _ change: (inout ZoomKey) -> Void) {
        var n = keys
        change(&n[i])
        write(n)
    }

    private func add() {
        model.pause()
        let t = clip.inner(model.time)
        if keys.contains(where: { abs($0.t - t) < 0.03 }) { return model.say("มีคีย์ซูมอยู่ที่หัวอ่านแล้ว") }
        // the first key keeps the picture as it is; later ones push in
        write(keys + [ZoomKey(t: t, scale: keys.isEmpty ? 1 : 1.3, x: 0.5, y: 0.5)])
    }
}
