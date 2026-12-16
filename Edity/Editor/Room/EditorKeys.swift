import SwiftUI

/// The website's keyboard shortcuts for an iPad with a keyboard. Holding ⌘ lists them with these names.
struct EditorKeys: View {
    let model: EditorModel
    let stage: StageState
    let timeline: TimelineState
    @Binding var full: Bool
    let export: () -> Void

    private struct Key: Identifiable {
        let id: String, key: KeyEquivalent, with: EventModifiers, run: () -> Void
        init(_ name: String, _ key: KeyEquivalent, _ with: EventModifiers = [], _ run: @escaping () -> Void) { (id, self.key, self.with, self.run) = (name, key, with, run) }
    }

    var body: some View {
        ZStack { ForEach(keys) { k in Button(k.id, action: k.run).keyboardShortcut(k.key, modifiers: k.with) } }
            .opacity(0).frame(width: 0, height: 0).allowsHitTesting(false).accessibilityHidden(true)
    }

    private var keys: [Key] { playing + cutting + picking + looking }

    private var playing: [Key] {
        let tick = TimeScale.tick(model.pps), small = tick.step / Double(tick.minor)
        return [
            Key("เล่น / หยุด", .space) { model.toggle() },
            Key("ถอยหนึ่งเฟรม", .leftArrow) { model.step(-1) },
            Key("ไปข้างหน้าหนึ่งเฟรม", .rightArrow) { model.step(1) },
            Key("ถอยทีละขีดเล็กของไม้บรรทัด", ",") { go(by: -small) },
            Key("ไปข้างหน้าทีละขีดเล็กของไม้บรรทัด", ".") { go(by: small) },
            Key("ถอย 1 วินาที", .leftArrow, .shift) { go(by: -1) },
            Key("ไปข้างหน้า 1 วินาที", .rightArrow, .shift) { go(by: 1) },
            Key("ไปรอยตัดก่อนหน้า", .upArrow) { model.pause(); model.jump(-1) },
            Key("ไปรอยตัดถัดไป", .downArrow) { model.pause(); model.jump(1) },
            Key("ไปต้นคลิป", .home) { go(by: -model.time) },
            Key("ไปท้ายคลิป", .end) { go(by: model.length) },
        ]
    }

    private var cutting: [Key] {
        [
            Key("ตัดคลิปที่หัวอ่าน", "b", .command) { model.split() },
            Key("ตัดทิ้งด้านซ้ายของหัวอ่าน", "q") { model.cut(left: true) },
            Key("ตัดทิ้งด้านขวาของหัวอ่าน", "w") { model.cut(left: false) },
            Key("ลบคลิปที่เลือก", .delete) { if !model.selection.isEmpty { model.delete() } },
            Key("ทำสำเนา", "d", .command) { model.duplicate() },
            Key("เครื่องมือเลือกและย้าย", "a") { model.blade = false },
            Key("เครื่องมือใบมีด (แตะเพื่อตัด)", "b") { model.blade = true },
            Key("ปักหมุดที่หัวอ่าน", "m") { model.addMarker() },
        ]
    }

    private var picking: [Key] {
        [
            Key("เลือกทุกชิ้น", "a", .command) { model.selectAll() },
            Key("คัดลอก", "c", .command) { model.copy() },
            Key("ตัดไปวางที่อื่น", "x", .command) { model.cutOut() },
            Key("วางที่หัวอ่าน", "v", .command) { model.paste() },
            Key("เลิกเลือก / วางใบมีด", .escape) { if model.blade { model.blade = false } else { model.choosing = false; model.select([]) } },
            Key("ย้อนกลับ", "z", .command) { model.undo() },
            Key("ทำซ้ำ", "z", [.command, .shift]) { model.redo() },
        ]
    }

    private var looking: [Key] {
        [
            Key("ซูมไทม์ไลน์เข้า", "=", .command) { model.pps = TimeScale.clamp(model.pps * 1.25) },
            Key("ซูมไทม์ไลน์ออก", "-", .command) { model.pps = TimeScale.clamp(model.pps / 1.25) },
            Key("ให้ทั้งคลิปพอดีจอ", "z", .shift) { model.showAll(in: timeline) },
            Key("ซูมจอพรีวิวเข้า", "=") { zoom(1.25) },
            Key("ซูมจอพรีวิวออก", "-") { zoom(1 / 1.25) },
            Key("จอพรีวิวพอดีจอ", "0") { stage.fit(); model.redraw?() },
            Key("เปิด / ปิดการดูดเข้าหาขอบคลิป", "n") { model.snapping.toggle() },
            Key("เปิด / ปิดแทร็กหลักชิดกันเอง", "p") { model.magnet.toggle() },
            Key("ดูตัวอย่างเต็มจอ", "f", [.command, .shift]) { full.toggle() },
            Key("ส่งออกวิดีโอ", "e", .command) { if model.length > 0 { export() } },
        ]
    }

    private func go(by seconds: Double) {
        model.pause()
        model.seek(model.time + seconds)
    }

    private func zoom(_ by: CGFloat) {
        stage.zoom(to: stage.zoom * by, around: CGPoint(x: stage.area.width / 2, y: stage.area.height / 2))
        stage.settle()
        model.redraw?()
    }
}

extension EditorModel {
    /// the whole clip across the screen
    func showAll(in timeline: TimelineState) {
        withAnimation(.move) { pps = TimeScale.clamp(Double(timeline.size.width - TimelinePlan.heads - 24) / max(0.1, length)) }
        pause()
        seek(length / 2)
    }
}
