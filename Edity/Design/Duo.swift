import SwiftUI

/// Our two-tone icons. They name a thing or a place; SF Symbols stay for plain controls (back, close, chevron, plus, search).
struct Duo: View {
    let icon: DuoIcon
    var size: CGFloat = 24
    /// white on an ink ground
    var onInk = false

    init(_ icon: DuoIcon, _ size: CGFloat = 24, onInk: Bool = false) { self.icon = icon; self.size = size; self.onInk = onInk }

    var body: some View {
        Canvas { context, box in
            let k = box.width / 32
            for (path, layer) in DuoPaths.shared.of(icon) {
                let p = path.applying(.init(scaleX: k, y: k))
                if let f = layer.fill { context.fill(p, with: .color(colour(f))) }
                if let s = layer.stroke { context.stroke(p, with: .color(colour(s)), style: StrokeStyle(lineWidth: layer.width * k, lineCap: .round, lineJoin: .round, dash: layer.dash.map { $0 * k })) }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func colour(_ role: DuoRole) -> Color {
        switch role {
        case .main: onInk ? .white : .ink
        case .soft: onInk ? Color(hex: 0x8f9aa6) : Color(hex: 0xa6afbb)
        case .cut: onInk ? .ink : .white
        }
    }
}

/// The generated path strings (M L C Z), read once.
private final class DuoPaths: @unchecked Sendable {
    static let shared = DuoPaths()
    private var kept: [DuoIcon: [(Path, DuoLayer)]] = [:]
    private let lock = NSLock()

    func of(_ icon: DuoIcon) -> [(Path, DuoLayer)] {
        lock.withLock {
            if let hit = kept[icon] { return hit }
            let made = icon.layers.map { (Path(svg: $0.d), $0) }
            kept[icon] = made
            return made
        }
    }
}

extension Path {
    init(svg d: String) {
        self.init()
        var numbers: [CGFloat] = [], command: Character = "M", word = ""
        func flush() { if let v = Double(word) { numbers.append(CGFloat(v)) }; word = "" }
        func draw(_ path: inout Path) {
            func pt(_ i: Int) -> CGPoint { CGPoint(x: numbers[i], y: numbers[i + 1]) }
            switch command {
            case "M": for i in stride(from: 0, to: numbers.count - 1, by: 2) { i == 0 ? path.move(to: pt(0)) : path.addLine(to: pt(i)) }
            case "L": for i in stride(from: 0, to: numbers.count - 1, by: 2) { path.addLine(to: pt(i)) }
            case "C": for i in stride(from: 0, to: numbers.count - 5, by: 6) { path.addCurve(to: pt(i + 4), control1: pt(i), control2: pt(i + 2)) }
            case "Z": path.closeSubpath()
            default: break
            }
            numbers = []
        }
        var started = false
        for ch in d {
            if ch.isLetter, ch != "e" {
                flush()
                if started { draw(&self) }
                command = ch
                started = true
            } else if ch == " " || ch == "," { flush() }
            else if ch == "-", !word.isEmpty, word.last != "e" { flush(); word = "-" }
            else { word.append(ch) }
        }
        flush()
        if started { draw(&self) }
    }
}
