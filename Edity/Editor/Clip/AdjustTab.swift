import SwiftUI

/// Colour and light, the curve, one family of colours at a time, the green screen and the mask.
struct AdjustTab: View {
    let model: EditorModel
    let clip: Clip
    private var f: FilterSettings { clip.look }

    var body: some View {
        PanelPart("ฟิลเตอร์สำเร็จรูป", action: f.isChanged ? "คืนค่าเดิม" : nil, run: { model.change(clip.id) { $0.filter = .plain } }) {
            ChipWrap { ForEach(EditorCatalog.looks) { l in Chip(l.label, on: f.preset == l.id) { model.change(clip.id) { $0.filter = l.filter } } } }
        }
        PanelPart("แสง") {
            row("ความสว่าง", f.brightness, 0.5...1.6, { Shown.signed($0 - 1) }) { $0.brightness = $1 }
            row("คอนทราสต์", f.contrast, 0.5...1.6, { Shown.signed($0 - 1) }) { $0.contrast = $1 }
            row("ส่วนสว่าง", f.highlights ?? 0, -1...1, Shown.signed) { $0.highlights = Self.some($1) }
            row("ส่วนมืด", f.shadows ?? 0, -1...1, Shown.signed) { $0.shadows = Self.some($1) }
            row("ซีดจาง", f.fade ?? 0, 0...1, Shown.whole) { $0.fade = Self.some($1) }
            row("ขอบมืด", f.vignette, 0...1, Shown.whole) { $0.vignette = $1 }
        }
        PanelPart("สี") {
            row("ความสด", f.saturation, 0...2, { Shown.signed($0 - 1) }) { $0.saturation = $1 }
            row("เย็น–อุ่น", f.temperature, -1...1, Shown.signed) { $0.temperature = $1 }
            row("เขียว–ชมพู", f.tint ?? 0, -1...1, Shown.signed) { $0.tint = Self.some($1) }
            row("เฉดสี", f.hue ?? 0, -180...180, step: 1, Shown.degrees) { $0.hue = abs($1) < 1 ? nil : $1 }
        }
        PanelPart("ความคมและเนื้อภาพ") {
            row("คมชัด", f.sharpen ?? 0, 0...1, Shown.whole) { $0.sharpen = Self.some($1) }
            row("เกรนฟิล์ม", f.grain ?? 0, 0...1, Shown.whole) { $0.grain = Self.some($1) }
            row("เบลอ", f.blur, 0...20, step: 0.5, { String(format: "%.1f", $0) }) { $0.blur = $1 }
        }
        CurvePart(model: model, clip: clip)
        FamiliesPart(model: model, clip: clip)
        GreenScreenPart(model: model, clip: clip)
        MaskPart(model: model, clip: clip)
    }

    /// so close to nothing that it is nothing
    static func some(_ v: Double) -> Double? { abs(v) < 0.01 ? nil : v }

    private func row(_ label: String, _ value: Double, _ range: ClosedRange<Double>, step: Double = 0.01, _ shown: @escaping (Double) -> String, _ write: @escaping (inout FilterSettings, Double) -> Void) -> some View {
        ClipSlider(model, clip, label, value, range, step: step, shown: shown) { c, v in
            var n = c.look
            write(&n, v)
            n.preset = "custom"
            c.filter = n
        }
    }
}

/// One family of colours: its shade, how strong and how light.
private struct FamiliesPart: View {
    let model: EditorModel
    let clip: Clip
    @State private var family = "red"
    private static let families = [("red", "แดง"), ("yellow", "เหลือง"), ("green", "เขียว"), ("cyan", "ฟ้าอมเขียว"), ("blue", "น้ำเงิน"), ("magenta", "ม่วงชมพู")]

    private func moved(_ s: HueShift?) -> Bool { s.map { abs($0.hue) >= 0.01 || abs($0.sat) >= 0.01 || abs($0.lum) >= 0.01 } ?? false }

    var body: some View {
        let all = clip.look.hsl, now = all?[family] ?? HueShift()
        PanelPart("ปรับทีละสี", action: all == nil ? nil : "คืนค่าทุกสี", run: { model.change(clip.id) { c in var f = c.look; f.hsl = nil; f.preset = "custom"; c.filter = f } }) {
            ChipWrap {
                ForEach(Self.families, id: \.0) { key, name in Chip(moved(all?[key]) ? "\(name) (ปรับแล้ว)" : name, on: key == family) { family = key } }
            }
            row("เฉด", now.hue, { let n = Int(($0 * 30).rounded()); return n > 0 ? "+\(n)°" : "\(n)°" }, \.hue)
            row("ความสด", now.sat, Shown.signed, \.sat)
            row("ความสว่าง", now.lum, Shown.signed, \.lum)
            PanelHint("มีผลเฉพาะส่วนของภาพที่เป็นสี\(Self.families.first { $0.0 == family }?.1 ?? "") ส่วนที่เป็นสีเทา ขาว หรือดำไม่เปลี่ยน")
        }
    }

    private func row(_ label: String, _ value: Double, _ shown: @escaping (Double) -> String, _ key: WritableKeyPath<HueShift, Double>) -> some View {
        ClipSlider(model, clip, label, value, -1...1, shown: shown) { c, v in
            var f = c.look, all = f.hsl ?? [:], one = all[family] ?? HueShift()
            one[keyPath: key] = v
            all[family] = one
            all = all.filter { moved($0.value) }
            f.hsl = all.isEmpty ? nil : all
            f.preset = "custom"
            c.filter = f
        }
    }
}

private struct GreenScreenPart: View {
    let model: EditorModel
    let clip: Clip

    var body: some View {
        PanelPart("กรีนสกรีน (ลบสีพื้นหลัง)") {
            PanelSwitch("เปิดใช้", clip.chroma != nil) { v in
                model.picking = false
                model.change(clip.id) { $0.chroma = v ? .first : nil }
            }
            if let k = clip.chroma {
                ColourPick("สีที่ลบ", k.color) { v in model.trail { TimelineOps.change($0, clip.id) { $0.chroma?.color = v } } }
                Button {
                    model.pause()
                    model.picking.toggle()
                } label: { Label(model.picking ? "แตะบนภาพตรงสีที่จะลบ กดอีกครั้งเพื่อยกเลิก" : "ดูดสีจากภาพ", systemImage: "eyedropper").frame(maxWidth: .infinity) }
                    .buttonStyle(PillStyle(kind: model.picking ? .sky : .line, small: true))
                ClipSlider(model, clip, "ช่วงสีที่ลบ", k.tolerance, 0...1, shown: Shown.whole) { $0.chroma?.tolerance = $1 }
                ClipSlider(model, clip, "ขอบนุ่ม", k.softness, 0...1, shown: Shown.whole) { $0.chroma?.softness = $1 }
                ClipSlider(model, clip, "ลดสีสะท้อน", k.spill, 0...1, shown: Shown.whole) { $0.chroma?.spill = $1 }
                PanelHint("วางคลิปนี้ไว้แทร็กบน แล้ววางภาพพื้นหลังใหม่ไว้แทร็กล่าง ส่วนที่ถูกลบจะเห็นทะลุลงไป")
            } else { PanelHint("ใช้กับคลิปที่ถ่ายหน้าฉากสีเดียว เช่น ผ้าเขียวหรือผ้าน้ำเงิน สีนั้นจะหายไปและเห็นชั้นที่อยู่ข้างล่างแทน") }
        }
        .onDisappear { model.picking = false }
    }
}

private struct MaskPart: View {
    let model: EditorModel
    let clip: Clip
    private func percent(_ v: Double) -> String { "\(Int(v.rounded()))%" }

    var body: some View {
        PanelPart("มาสก์ (โชว์เฉพาะบางส่วน)") {
            ChipWrap {
                Chip("ไม่มี", on: clip.mask == nil) { model.change(clip.id) { $0.mask = nil } }
                ForEach([("rect", "สี่เหลี่ยม"), ("ellipse", "วงรี")], id: \.0) { shape, name in
                    Chip(name, on: clip.mask?.shape == shape) { model.change(clip.id) { var m = $0.mask ?? .first; m.shape = shape; $0.mask = m } }
                }
            }
            if let m = clip.mask {
                ClipSlider(model, clip, "ซ้าย–ขวา", m.x * 100, 0...100, step: 0.5, shown: percent) { $0.mask?.x = $1 / 100 }
                ClipSlider(model, clip, "บน–ล่าง", m.y * 100, 0...100, step: 0.5, shown: percent) { $0.mask?.y = $1 / 100 }
                ClipSlider(model, clip, "กว้าง", m.w * 100, 2...150, step: 0.5, shown: percent) { $0.mask?.w = $1 / 100 }
                ClipSlider(model, clip, "สูง", m.h * 100, 2...150, step: 0.5, shown: percent) { $0.mask?.h = $1 / 100 }
                ClipSlider(model, clip, "ขอบนุ่ม", m.feather, 0...1, shown: Shown.whole) { $0.mask?.feather = $1 }
                PanelSwitch("กลับด้าน", m.invert == true) { v in model.change(clip.id) { $0.mask?.invert = v ? true : nil } }
                PanelHint("บนภาพ ลากกรอบเส้นประเพื่อย้ายมาสก์ และลากจุดที่มุมกรอบเพื่อปรับขนาด")
            } else { PanelHint("เลือกรูปร่าง แล้วภาพจะเหลือเฉพาะส่วนที่อยู่ในกรอบ ใช้ทำภาพวงกลม หรือเน้นสินค้าตรงกลางจอ") }
        }
    }
}
