import CoreGraphics
import Foundation
import simd

/// A colour as a project writes it: #rgb, #rrggbb, #rrggbbaa, rgb() or rgba(). Values stay as written (encoded sRGB), never made linear.
struct InkColour: Hashable, Sendable {
    var r: Double, g: Double, b: Double, a: Double = 1

    static let white = InkColour(r: 1, g: 1, b: 1), black = InkColour(r: 0, g: 0, b: 0)

    init(r: Double, g: Double, b: Double, a: Double = 1) { (self.r, self.g, self.b, self.a) = (r, g, b, a) }

    init?(_ text: String?) {
        guard let s = text?.trimmingCharacters(in: .whitespaces).lowercased(), !s.isEmpty else { return nil }
        if s.hasPrefix("#") {
            var h = String(s.dropFirst())
            if h.count == 3 || h.count == 4 { h = h.map { "\($0)\($0)" }.joined() }
            guard h.count == 6 || h.count == 8, let v = UInt64(h, radix: 16) else { return nil }
            let full = h.count == 8 ? v : v << 8 | 0xff
            self.init(r: Double(full >> 24 & 0xff) / 255, g: Double(full >> 16 & 0xff) / 255, b: Double(full >> 8 & 0xff) / 255, a: Double(full & 0xff) / 255)
            return
        }
        if s.hasPrefix("rgb"), let open = s.firstIndex(of: "("), let close = s.lastIndex(of: ")") {
            let parts = s[s.index(after: open)..<close].split(whereSeparator: { ", /".contains($0) }).map(String.init)
            guard parts.count >= 3 else { return nil }
            func channel(_ t: String) -> Double { (t.hasSuffix("%") ? (Double(t.dropLast()) ?? 0) / 100 : (Double(t) ?? 0) / 255).clamped(0...1) }
            let a = parts.count > 3 ? (parts[3].hasSuffix("%") ? (Double(parts[3].dropLast()) ?? 100) / 100 : Double(parts[3]) ?? 1) : 1
            self.init(r: channel(parts[0]), g: channel(parts[1]), b: channel(parts[2]), a: a.clamped(0...1))
            return
        }
        switch s {
        case "white": self = .white
        case "black": self = .black
        case "transparent": self = InkColour(r: 0, g: 0, b: 0, a: 0)
        default: return nil
        }
    }

    var hex: String { String(format: "#%02x%02x%02x", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded())) }
    var rgb: SIMD3<Float> { SIMD3(Float(r), Float(g), Float(b)) }
    func premultiplied(_ alpha: Double = 1) -> SIMD4<Float> {
        let k = a * alpha
        return SIMD4(Float(r * k), Float(g * k), Float(b * k), Float(k))
    }

    static let space = CGColorSpace(name: CGColorSpace.sRGB)!
    var cg: CGColor { CGColor(colorSpace: Self.space, components: [r, g, b, a])! }
}
