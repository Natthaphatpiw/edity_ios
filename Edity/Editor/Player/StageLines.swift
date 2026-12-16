import SwiftUI

/// What lies over the picture while editing: the line and handles of the picked layer, its mask, the centre guides and the safe zones.
struct StageLines: View {
    let model: EditorModel
    let stage: StageState

    var body: some View {
        let frame = stage.frame(model.project.aspectRatio.frame)
        GeometryReader { g in
            let area = CGRect(origin: .zero, size: g.size)
            if frame.width > 1 {
                if let view = model.safeView, model.project.aspectRatio == .n916 { SafeZones(area: view.area).frame(width: frame.width, height: frame.height).position(frame.centre) }
                if stage.guideX { Rectangle().fill(Color.sky).frame(width: 1.5, height: frame.height).position(x: frame.midX, y: frame.midY) }
                if stage.guideY { Rectangle().fill(Color.sky).frame(width: frame.width, height: 1.5).position(x: frame.midX, y: frame.midY) }
                if !model.playing, !model.picking {
                    ForEach(picked(frame)) { line($0, of: frame, in: area) }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func picked(_ frame: CGRect) -> [LayerBox] { stage.boxes.filter { model.selection.contains($0.id) }.map { $0.on(frame) } }

    @ViewBuilder private func line(_ box: LayerBox, of frame: CGRect, in area: CGRect) -> some View {
        Outline(box: box).stroke(.white.opacity(0.8), lineWidth: 4)
        Outline(box: box).stroke(Color.sky, lineWidth: 2)
        if let c = model.clip, !model.project.isLocked(c) {
            let h = StageHandles(box, in: area)
            knob("arrow.up.left.and.arrow.down.right").position(h.scale)
            knob("arrow.clockwise").position(h.turn)
            if model.panel == .clip, model.tab == .adjust, let m = c.mask {
                let shape = MaskShape(m, c, box)
                Outline(box: shape.box, oval: shape.isOval).stroke(Color.ink.opacity(0.6), lineWidth: 4)
                Outline(box: shape.box, oval: shape.isOval).stroke(.white, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                Circle().fill(.white).frame(width: 22, height: 22).overlay { Circle().strokeBorder(Color.ink, lineWidth: 2) }.position(shape.corner)
            }
        }
    }

    private func knob(_ symbol: String) -> some View {
        Image(systemName: symbol).font(.fixed(12, .semibold)).foregroundStyle(Color.ink).frame(width: 26, height: 26).background(.white, in: .circle).overlay { Circle().strokeBorder(Color.sky, lineWidth: 1.5) }
    }
}

private struct Outline: Shape {
    let box: LayerBox
    var oval = false
    func path(in _: CGRect) -> Path {
        let r = CGRect(x: -box.size.width / 2, y: -box.size.height / 2, width: box.size.width, height: box.size.height)
        return (oval ? Path(ellipseIn: r) : Path(r)).applying(CGAffineTransform(translationX: box.centre.x, y: box.centre.y).rotated(by: box.rotation * .pi / 180))
    }
}

extension CGRect { var centre: CGPoint { CGPoint(x: midX, y: midY) } }

/// The parts of a 9:16 clip that an app's own buttons and captions cover, and the 3:4 a profile grid shows.
struct SafeZones: View {
    let area: EditorCatalog.SafeArea

    var body: some View {
        Canvas { g, size in
            let w = size.width, h = size.height, dash = StrokeStyle(lineWidth: 1, dash: [4, 3])
            let top = area.top * h, low = h - area.bottom * h, from = max(area.top, area.rightFrom) * h
            var bands = [CGRect(x: 0, y: 0, width: w, height: top), CGRect(x: 0, y: low, width: w, height: h - low), CGRect(x: 0, y: top, width: area.left * w, height: low - top), CGRect(x: w - area.right * w, y: from, width: area.right * w, height: max(0, low - from))]
            if let c = area.corner { bands.append(CGRect(x: 0, y: top, width: c.x * w, height: max(0, c.y * h - top))) }
            for b in bands {
                g.fill(Path(b), with: .color(.bad.opacity(0.15)))
                g.stroke(Path(b), with: .color(.bad.opacity(0.8)), style: dash)
            }
            let grid = CGRect(x: 0, y: h * 0.125, width: w, height: h * 0.75)
            g.stroke(Path(grid), with: .color(.white.opacity(0.8)), style: dash)
            let label = g.resolve(Text("กรอบปกโปรไฟล์").font(.fixed(12)).foregroundStyle(Color.white))
            let s = label.measure(in: size), r = CGRect(x: 4, y: grid.maxY + 2, width: s.width + 8, height: s.height + 2)
            g.fill(Path(roundedRect: r, cornerRadius: 4), with: .color(.ink.opacity(0.7)))
            g.draw(label, at: CGPoint(x: r.midX, y: r.midY))
        }
    }
}
