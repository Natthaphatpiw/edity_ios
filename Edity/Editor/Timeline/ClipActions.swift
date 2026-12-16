import SwiftUI

/// The tiles under the rows: what can be done at the playhead and with the picked clip.
struct ClipActions: View {
    let model: EditorModel
    let state: TimelineState
    @State private var freezing = false
    private static let scales: [Double] = [120, 60, 10, 1, 0.1, 0.01, 0.001, 0.0001, 0.00001, 0.000001]

    var body: some View {
        let picked = !model.selection.isEmpty, empty = model.project.clips.isEmpty
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                // always there, so that the tiles beside it never move under a finger
                tile("slider.horizontal.3", "ปรับแต่ง", model.clip != nil ? .ink : .plain, hint: "ปรับแต่งคลิปที่เลือก หรือคลิปที่หัวอ่าน") { model.open(model.tab, for: { _ in true }, else: "เลือกคลิปก่อน") }.disabled(empty)
                tile("square.split.2x1", "แยก", hint: "ตัดคลิปที่หัวอ่าน") { model.split() }.disabled(empty)
                tile("trash", "ลบ", .red) { model.delete() }.disabled(!picked)
                tile("plus.square.on.square", "ทำสำเนา") { model.duplicate() }.disabled(!picked)
                tile("gauge.with.dots.needle.50percent", "ความเร็ว") { model.openSpeed() }.disabled(empty)
                tile("arrow.left.to.line", "ตัดซ้าย", hint: "ตัดทิ้งด้านซ้ายของหัวอ่าน") { model.cut(left: true) }.disabled(empty)
                tile("arrow.right.to.line", "ตัดขวา", hint: "ตัดทิ้งด้านขวาของหัวอ่าน") { model.cut(left: false) }.disabled(empty)
                tile("speaker.slash", "ปิดเสียง", hint: "ปิดหรือเปิดเสียงของคลิป") { model.mute() }.disabled(empty)
                tile("snowflake", "หยุดภาพ", hint: "หยุดภาพ 3 วินาทีที่หัวอ่าน") { freezing = true; Task { await model.freeze(); freezing = false } }.disabled(freezing || empty)
                tile("rotate.right", "หมุน", hint: "หมุน 90 องศา") { model.rotate() }.disabled(empty)
                tile("arrow.left.and.right.righttriangle.left.righttriangle.right", "กลับด้าน", hint: "กลับด้านซ้ายขวา") { model.mirror() }.disabled(empty)
                tile("crop", "ครอป", hint: "ครอปภาพ") { model.openCrop() }.disabled(empty)
                tile("flag", "ปักหมุด", hint: "ปักหมุดที่หัวอ่าน") { model.addMarker() }.disabled(empty)
                more
            }
            .padding(.horizontal, 10)
        }
        .scrollIndicators(.hidden)
        .frame(height: 64)
    }

    @ViewBuilder private var more: some View {
        tile("doc.on.doc", "คัดลอก") { model.copy() }.disabled(model.selection.isEmpty)
        tile("scissors.badge.ellipsis", "ตัดไปวาง", hint: "ตัดไปวางที่อื่น") { model.cutOut() }.disabled(model.selection.isEmpty)
        tile("doc.on.clipboard", "วาง", hint: "วางที่หัวอ่าน") { model.paste() }.disabled(model.clipboard.isEmpty)
        tile("checkmark.circle", "เลือกหลายชิ้น", model.choosing ? .ink : .plain) {
            model.choosing.toggle()
            if !model.choosing, model.selection.count > 1 { model.select([]) }
        }
        if model.choosing { tile("checklist", "เลือกทุกชิ้น") { model.selectAll() } }
        tile("scissors", "ใบมีด", model.blade ? .ink : .plain, hint: "ใบมีด แตะตรงไหนตัดตรงนั้น") { model.blade.toggle() }
        tile("align.horizontal.left", "ดูดขอบ", model.snapping ? .ink : .plain, hint: "ดูดเข้าหาขอบคลิปและหัวอ่าน") { model.snapping.toggle() }
        tile("arrow.right.and.line.vertical.and.arrow.left", "ชิดกันเอง", model.magnet ? .ink : .plain, hint: "แทร็กหลักชิดกันเอง ไม่เหลือช่องว่าง") { model.magnet.toggle() }
        tile("backward.frame", "ถอยเฟรม", hint: "ถอยหนึ่งเฟรม") { model.step(-1) }
        tile("forward.frame", "ไปหนึ่งเฟรม", hint: "ไปข้างหน้าหนึ่งเฟรม") { model.step(1) }
        tile("backward.end", "รอยตัดก่อน", hint: "ไปรอยตัดก่อนหน้า") { model.pause(); model.jump(-1) }
        tile("forward.end", "รอยตัดถัดไป", hint: "ไปรอยตัดถัดไป") { model.pause(); model.jump(1) }
        tile("arrow.left.and.right.square", "พอดีจอ", hint: "ให้ทั้งคลิปพอดีความกว้างจอ") { model.showAll(in: state) }
        Menu {
            Picker("ความละเอียดของเวลา", selection: Binding { TimeScale.tick(model.pps).step } set: { step in model.pps = TimeScale.pps(for: step) }) {
                ForEach(Self.scales, id: \.self) { Text("ขีดละ \(TimeScale.label($0))").tag($0) }
            }
        } label: { ActionTile(symbol: "ruler", label: "ขีดละ \(TimeScale.label(TimeScale.tick(model.pps).step))", tone: .plain) }
            .accessibilityLabel("ความละเอียดของเวลา ตอนนี้ขีดละ \(TimeScale.label(TimeScale.tick(model.pps).step))")
        tile("list.bullet.rectangle", "รายละเอียด", hint: "รายละเอียดโปรเจกต์") { model.panel = .project }
    }

    private func tile(_ symbol: String, _ label: String, _ tone: ActionTile.Tone = .plain, hint: String? = nil, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { ActionTile(symbol: symbol, label: label, tone: tone) }.buttonStyle(Press()).accessibilityLabel(hint ?? label).accessibilityAddTraits(tone == .ink ? .isSelected : [])
    }
}

struct ActionTile: View {
    enum Tone { case plain, ink, red }
    let symbol: String, label: String
    var tone = Tone.plain
    @Environment(\.isEnabled) private var enabled

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: symbol).font(.fixed(18)).frame(height: 22)
            Text(label).font(.fixed(12, .medium)).monospacedDigit().lineLimit(1).fixedSize()
        }
        .foregroundStyle(tone == .ink ? .white : tone == .red ? .bad : .ink)
        .padding(.horizontal, 8).frame(minWidth: 68, minHeight: 62)
        .background(tone == .ink ? .ink : tone == .red ? .badTint : Color.n100, in: .rect(cornerRadius: 18, style: .continuous))
        .opacity(enabled ? 1 : 0.4).contentShape(.rect)
    }
}
