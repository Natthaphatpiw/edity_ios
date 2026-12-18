import SwiftUI

/// Place and size, crop, frame and time of a clip; what a sticker shows and how strong an effect is.
struct BasicTab: View {
    let model: EditorModel
    let clip: Clip
    private var onMain: Bool { clip.trackId == model.project.main.id }

    var body: some View {
        if clip.isSticker {
            PanelPart("สติกเกอร์") {
                PanelRow("อีโมจิ") {
                    TextField("", text: Binding { clip.emoji ?? "" } set: { v in model.trail { TimelineOps.change($0, clip.id) { $0.emoji = v } } }).font(.app(.title)).multilineTextAlignment(.center).frame(width: 88, height: 48).background(.n100, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous)).typedBox(Metrics.tileRadius).accessibilityLabel("อีโมจิของสติกเกอร์")
                }
                ClipSlider(model, clip, "ขนาด", clip.stickerSize, 40...600, step: 1, shown: Shown.plain) { $0.size = $1 }
            }
        }
        if clip.isEffect {
            PanelPart("เอฟเฟกต์") {
                MenuPick("แบบ", clip.effect ?? .flash, Labels.effectLabels.items.map { (EffectKind(rawValue: $0.id), $0.label) }) { v in model.change(clip.id) { $0.effect = v } }
                ClipSlider(model, clip, "ความแรง", clip.strength, 0...1, shown: Shown.percent) { $0.intensity = $1 }
            }
        }
        if clip.isPlaced { PlacePart(model: model, clip: clip) }
        if clip.isMedia {
            CropPart(model: model, clip: clip)
            if !onMain {
                PanelPart("กรอบภาพ / PiP") {
                    MenuPick("แบบ", clip.frame ?? ImageFrame.none, Labels.frameLabels.items.map { (ImageFrame(rawValue: $0.id), $0.label) }) { v in model.change(clip.id) { $0.frame = v == ImageFrame.none ? nil : v } }
                }
            }
        }
        TimePart(model: model, clip: clip)
    }
}

/// Where a clip lies, how large and how turned. Every value here can be keyframed.
struct PlacePart: View {
    let model: EditorModel
    let clip: Clip
    private static let blends: [(BlendMode, String)] = [
        (.normal, "ปกติ"), (.screen, "สกรีน (สว่างขึ้น)"), (.lighten, "เอาส่วนสว่าง"), (.multiply, "คูณ (มืดลง)"), (.darken, "เอาส่วนมืด"), (.overlay, "โอเวอร์เลย์"), (.softLight, "แสงนุ่ม"), (.hardLight, "แสงจัด"), (.difference, "ส่วนต่างสี"),
    ]

    var body: some View {
        PanelPart("ตำแหน่งและขนาด", action: "คืนค่าเดิม", run: back) {
            KeyedSlider(model, clip, "x", "ซ้าย–ขวา", name: "ตำแหน่งซ้าย–ขวา", -20...120, step: 0.5, scale: 100) { "\(Int($0.rounded()))%" }
            KeyedSlider(model, clip, "y", "บน–ล่าง", name: "ตำแหน่งบน–ล่าง", -20...120, step: 0.5, scale: 100) { "\(Int($0.rounded()))%" }
            KeyedSlider(model, clip, "scale", "ขนาด", name: "ขนาด", 0.1...4, shown: Shown.times)
            KeyedSlider(model, clip, "rotation", "หมุน", name: "การหมุน", -180...180, step: 1, shown: Shown.degrees)
            ChipWrap {
                Chip("หมุน 90°", on: false) { model.rotate() }
                if clip.isMedia {
                    Chip("กลับซ้ายขวา", on: clip.flipH == true) { model.change(clip.id) { $0.flipH = $0.flipH == true ? nil : true } }
                    Chip("กลับบนล่าง", on: clip.flipV == true) { model.change(clip.id) { $0.flipV = $0.flipV == true ? nil : true } }
                }
            }
            KeyedSlider(model, clip, "opacity", "ทึบแสง", name: "ความทึบแสง", 0...1, shown: Shown.percent)
            if clip.isMedia {
                MenuPick("การเต็มจอ", clip.covers, [(true, "เต็มจอ (ตัดขอบที่เกิน)"), (false, "พอดีจอ (เห็นทั้งภาพ)")]) { v in model.change(clip.id) { $0.fit = v ? "cover" : "contain" } }
                MenuPick("ผสมกับชั้นล่าง", clip.blending, Self.blends) { v in model.change(clip.id) { $0.blend = v == .normal ? nil : v } }
            }
        }
    }

    /// back to the middle at full size, with no keys left on these values; words keep their height
    private func back() {
        model.change(clip.id) { c in
            let lt = c.inner(model.time)
            for p in ["x", "y", "scale", "rotation"] { c = Keyframes.clear(c, p, at: lt) }
            var place = c.place
            (place.x, place.y, place.scale, place.rotation) = (0.5, c.isMedia ? 0.5 : place.y, 1, 0)
            c.transform = place
        }
    }
}

struct CropPart: View {
    let model: EditorModel
    let clip: Clip
    private var crop: CropRect { clip.crop ?? CropRect() }
    private var shape: Double? { model.project.asset(clip.assetId)?.pixels.map { $0.width / $0.height } }

    var body: some View {
        PanelPart("ครอป", action: clip.crop == nil ? nil : "ไม่ครอป", run: { model.change(clip.id) { $0.crop = nil } }) {
            if let shape {
                ChipWrap {
                    ForEach([("9:16", 9.0 / 16), ("4:5", 0.8), ("1:1", 1), ("16:9", 16.0 / 9)], id: \.0) { name, r in
                        Chip(name, on: false) {
                            // evenly from both sides
                            let cut = shape > r ? (1 - r / shape) / 2 : (1 - shape / r) / 2
                            write(shape > r ? CropRect(left: cut, top: 0, right: cut, bottom: 0) : CropRect(left: 0, top: cut, right: 0, bottom: cut), live: false)
                        }
                    }
                }
                .accessibilityLabel("ครอปให้ได้สัดส่วน")
            }
            side("ตัดซ้าย", \.left, \.right)
            side("ตัดขวา", \.right, \.left)
            side("ตัดบน", \.top, \.bottom)
            side("ตัดล่าง", \.bottom, \.top)
        }
    }

    private func side(_ label: String, _ key: WritableKeyPath<CropRect, Double>, _ other: KeyPath<CropRect, Double>) -> some View {
        EditSlider(label, crop[keyPath: key] * 100, 0...max(0.5, 90 - crop[keyPath: other] * 100), step: 0.5, shown: { "\(Int($0.rounded()))%" }, began: { model.beginGesture() }, ended: { model.endGesture() }) { v in
            var c = crop
            c[keyPath: key] = v / 100
            write(c, live: true)
        }
    }

    private func write(_ c: CropRect, live: Bool) { model.change(clip.id, live: live) { $0.crop = c.left + c.top + c.right + c.bottom < 0.002 ? nil : c } }
}

struct TimePart: View {
    let model: EditorModel
    let clip: Clip

    var body: some View {
        PanelPart("เวลา") {
            if clip.trackId == model.project.main.id, model.magnet {
                PanelRow("เริ่มที่") { Text(TimeScale.clock(clip.start, 2)).font(.app(.small, .medium)).monospacedDigit() }
            } else {
                NumberPick("เริ่มที่", clip.start, 0...86_400, unit: "วิ") { v in model.change(clip.id) { $0.start = TimeScale.round(v) } }
            }
            NumberPick("ยาว", clip.duration, 0.1...86_400, unit: "วิ") { v in model.commit { model.fit(TimelineOps.change($0, clip.id) { $0.duration = TimeScale.round(v) }, clip.id) } }
        }
    }
}
