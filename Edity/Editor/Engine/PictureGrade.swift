import Foundation
import simd

/// The colour settings, the green screen and the mask of a clip as numbers for the picture pass.
enum PictureGrade {
    private static func on(_ v: Double?) -> Bool { abs(v ?? 0) >= 0.005 }

    /// the tools that are worked out per pixel on the website's "stage": with one of them the frame and the blurred ground take the finished colours too
    static func isStaged(_ c: Clip) -> Bool {
        let f = c.look
        return c.chroma != nil || c.mask != nil || on(f.highlights) || on(f.shadows) || on(f.sharpen) || on(f.grain) || !ToneCurveMath.isStraight(f.curve) || hasFamilies(f)
    }

    static func hasFamilies(_ f: FilterSettings) -> Bool { f.hsl?.values.contains { on($0.hue) || on($0.sat) || on($0.lum) } ?? false }

    static let families = ["red", "yellow", "green", "cyan", "blue", "magenta"]

    /// `framed` pictures never take warmth, tint, fade or the dark edge
    static func apply(_ c: Clip, framed: Bool, at t: Double, size: CGSize, to p: inout PictureData) {
        let f = c.look
        p.basic = SIMD4(f.brightness, f.contrast, f.saturation, (f.hue ?? 0) * .pi / 180)
        p.size.x = Float(size.width)
        p.size.y = Float(size.height)
        if !framed {
            let fade = f.fade ?? 0, tint = f.tint ?? 0
            p.tone = SIMD4(abs(f.temperature) > 0.01 ? f.temperature : 0, abs(tint) > 0.01 ? tint : 0, fade > 0.01 ? (min(1, fade) * 0.34 * 255).rounded() / 255 : 0, f.vignette > 0.01 ? f.vignette : 0)
        }
        guard isStaged(c) else { return }
        p.detail = SIMD4(on(f.highlights) ? f.highlights! : 0, on(f.shadows) ? f.shadows! : 0, on(f.sharpen) ? f.sharpen! * 1.5 : 0, on(f.grain) ? f.grain! : 0)
        p.flags.x = ToneCurveMath.isStraight(f.curve) ? 0 : 1
        if hasFamilies(f) {
            p.flags.y = 1
            let rows = families.map { k in f.hsl?[k].map { SIMD4<Float>($0.hue, $0.sat, $0.lum, 0) } ?? SIMD4(repeating: 0) }
            p.hsl = (rows[0], rows[1], rows[2], rows[3], rows[4], rows[5])
        }
        p.flags.z = Float((t * 24).rounded(.down).truncatingRemainder(dividingBy: 97) * 1.37)
        if let k = c.chroma {
            let colour = InkColour(k.color) ?? InkColour(ChromaKey.first.color)!
            p.key = SIMD4(colour.rgb, 0)
            p.keyOpt = SIMD4(1, 0.02 + k.tolerance * 0.5, 0.005 + k.softness * 0.3, k.spill)
        }
        if let m = c.mask {
            p.mask = SIMD4(m.x, m.y, m.w, m.h)
            p.maskOpt = SIMD4(m.shape == "rect" ? 1 : 2, m.feather, m.invert == true ? 1 : 0, 0)
        }
    }

    static func hash(_ c: Clip, at t: Double) -> Int {
        var h = Hasher()
        h.combine(c.filter)
        h.combine(c.chroma)
        h.combine(c.mask)
        if on(c.look.grain) { h.combine(Int(t * 24)) }
        return h.finalize()
    }
}
