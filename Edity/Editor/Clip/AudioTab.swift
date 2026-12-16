import SwiftUI

struct AudioTab: View {
    let model: EditorModel
    let clip: Clip

    var body: some View {
        PanelPart("เสียงของคลิป") {
            KeyedSlider(model, clip, "volume", "ระดับเสียง", name: "ระดับเสียง", 0...2, shown: Shown.percent)
            ClipSlider(model, clip, "ค่อย ๆ ดังขึ้น", clip.fadeIn ?? 0, 0...5, step: 0.1, shown: { String(format: "%.1f วิ", $0) }) { $0.fadeIn = $1 }
            ClipSlider(model, clip, "ค่อย ๆ เบาลง", clip.fadeOut ?? 0, 0...5, step: 0.1, shown: { String(format: "%.1f วิ", $0) }) { $0.fadeOut = $1 }
            PanelSwitch("ปิดเสียง", clip.isMuted) { v in model.change(clip.id) { $0.muted = v } }
            if clip.isAudio {
                PanelSwitch("วนซ้ำ", clip.loop == true) { v in model.change(clip.id) { $0.loop = v } }
                PanelSwitch("เบาลงตอนพูด", clip.duck == true) { v in model.change(clip.id) { $0.duck = v } }
            }
        }
        if clip.isAudio { TimePart(model: model, clip: clip) }
    }
}

struct SpeedTab: View {
    let model: EditorModel
    let clip: Clip

    var body: some View {
        PanelPart {
            EditSlider("ความเร็ว", clip.rate, 0.25...4, step: 0.05, shown: Shown.times, began: { model.beginGesture() }, ended: { model.endGesture() }) { v in
                // from the clip as it was, so a slide there and back changes nothing
                let base = model.gestureBase
                model.live { _ in model.fit(TimelineOps.setSpeed(base, clip.id, v), clip.id) }
            }
            ChipWrap {
                ForEach([0.5, 0.75, 1, 1.25, 1.5, 2, 3], id: \.self) { v in
                    Chip("\(v.formatted(.number.precision(.fractionLength(0...2))))×", on: abs(clip.rate - v) < 0.001) { model.commit { model.fit(TimelineOps.setSpeed($0, clip.id, v), clip.id) } }
                }
            }
            PanelHint("คลิปนี้จะยาว \(TimeScale.clock(clip.duration, 2)) เสียงจะแหลมขึ้นเมื่อเร่ง และทุ้มลงเมื่อหน่วง ทั้งตอนดูตัวอย่างและในไฟล์ที่ส่งออก")
        }
    }
}
