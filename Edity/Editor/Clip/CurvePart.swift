import SwiftUI

/// The tone curve: dark at the left, light at the right. A point is dragged, a touch on an empty spot makes a new one.
struct CurvePart: View {
    let model: EditorModel
    let clip: Clip
    @State private var held: Int?
    private static let side: CGFloat = 240
    private static let shapes: [(String, [CurvePoint])] = [
        ("คอนทราสต์", [p(0, 0), p(0.25, 0.18), p(0.75, 0.82), p(1, 1)]),
        ("สว่างขึ้น", [p(0, 0), p(0.5, 0.62), p(1, 1)]),
        ("มืดลง", [p(0, 0), p(0.5, 0.38), p(1, 1)]),
        ("ซีดแบบฟิล์ม", [p(0, 0.08), p(0.5, 0.5), p(1, 0.94)]),
    ]
    private static func p(_ x: Double, _ y: Double) -> CurvePoint { CurvePoint(x: x, y: y) }

    private var points: [CurvePoint] { ToneCurveMath.tidy(clip.look.curve) }

    var body: some View {
        let pts = points
        PanelPart("เส้นโค้งโทน", action: clip.look.curve == nil ? nil : "คืนเส้นตรง", run: { write([], live: false) }) {
            ChipWrap { ForEach(Self.shapes, id: \.0) { name, shape in Chip(name, on: pts == shape) { write(shape, live: false) } } }
            box(pts).frame(maxWidth: .infinity)
            HStack(spacing: 12) {
                PanelHint("ซ้ายคือส่วนมืด ขวาคือส่วนสว่าง ดึงเส้นขึ้นให้สว่าง ดึงลงให้มืด").frame(maxWidth: .infinity, alignment: .leading)
                Button("เพิ่มจุด", action: add).buttonStyle(.lineSmall).disabled(pts.count >= 8)
            }
        }
    }

    private func box(_ pts: [CurvePoint]) -> some View {
        Canvas { g, size in
            let s = size.width
            for i in 1...3 {
                let at = s * CGFloat(i) / 4
                g.stroke(Path { $0.move(to: CGPoint(x: at, y: 0)); $0.addLine(to: CGPoint(x: at, y: s)); $0.move(to: CGPoint(x: 0, y: at)); $0.addLine(to: CGPoint(x: s, y: at)) }, with: .color(.n200), lineWidth: 1)
            }
            g.stroke(Path { $0.move(to: CGPoint(x: 0, y: s)); $0.addLine(to: CGPoint(x: s, y: 0)) }, with: .color(.n300), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            let line = ToneCurveMath.line(pts)
            g.stroke(Path { path in
                for i in 0...64 {
                    let x = Double(i) / 64, at = CGPoint(x: x * s, y: (1 - line(x)) * s)
                    i == 0 ? path.move(to: at) : path.addLine(to: at)
                }
            }, with: .color(.ink), lineWidth: 2.5)
            for q in pts {
                let dot = CGRect(x: q.x * s - 7, y: (1 - q.y) * s - 7, width: 14, height: 14)
                g.fill(Path(ellipseIn: dot), with: .color(.white))
                g.stroke(Path(ellipseIn: dot), with: .color(.ink), lineWidth: 2.5)
            }
        }
        .frame(width: Self.side, height: Self.side).background(.n100, in: .rect(cornerRadius: 16, style: .continuous)).contentShape(.rect)
        .highPriorityGesture(DragGesture(minimumDistance: 0).onChanged(drag).onEnded { _ in held = nil; model.endGesture() })
        .accessibilityElement().accessibilityLabel("เส้นโค้งโทน").accessibilityValue(pts.map { "ความสว่างเดิม \(Int(($0.x * 100).rounded())) กลายเป็น \(Int(($0.y * 100).rounded()))" }.joined(separator: " "))
    }

    private func drag(_ d: DragGesture.Value) {
        let x = Double(d.location.x / Self.side), y = Double(1 - d.location.y / Self.side).clamped(0...1)
        var pts = points
        if held == nil {
            model.beginGesture()
            let near = pts.indices.min { far(pts[$0], x, y) < far(pts[$1], x, y) }
            if let near, far(pts[near], x, y) * Self.side < 26 { held = near } else {
                let at = x.clamped(0.02...0.98)
                pts = ToneCurveMath.tidy(pts + [CurvePoint(x: at, y: y)])
                guard let i = pts.firstIndex(where: { abs($0.x - at) < 0.004 }) else { return }
                held = i
                write(pts, live: true)
                Haptic.pick()
            }
            return
        }
        guard let i = held, pts.indices.contains(i) else { return }
        // the two ends only go up and down; pulled out of the box a point is gone
        let end = i == 0 || i == pts.count - 1
        if !end, d.location.y < -44 || d.location.y > Self.side + 44 {
            pts.remove(at: i)
            held = -1
            Haptic.tap()
        } else { pts[i] = CurvePoint(x: end ? pts[i].x : x.clamped(pts[i - 1].x + 0.02...max(pts[i - 1].x + 0.02, pts[i + 1].x - 0.02)), y: y) }
        write(pts, live: true)
    }

    private func far(_ p: CurvePoint, _ x: Double, _ y: Double) -> Double { hypot(p.x - x, p.y - y) }

    /// in the middle of the widest gap, on the line as it is now
    private func add() {
        let pts = points, line = ToneCurveMath.line(pts)
        guard let i = (0..<(pts.count - 1)).max(by: { pts[$0 + 1].x - pts[$0].x < pts[$1 + 1].x - pts[$1].x }) else { return }
        let x = (pts[i].x + pts[i + 1].x) / 2
        write(pts + [CurvePoint(x: x, y: line(x))], live: false)
    }

    private func write(_ list: [CurvePoint], live: Bool) {
        let pts = list.isEmpty ? [] : ToneCurveMath.tidy(list)
        model.change(clip.id, live: live) { c in
            var f = c.look
            f.curve = pts.isEmpty || (pts.count == 2 && ToneCurveMath.isStraight(pts)) ? nil : pts
            f.preset = "custom"
            c.filter = f
        }
    }
}
