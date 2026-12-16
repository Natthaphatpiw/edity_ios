import CoreGraphics
import Foundation
import Metal

// กรอบภาพ: the plate, its shadow and the picture inside. Sizes are px at 1080 measured in the clip's own space (`unit`), so a border keeps its
// width on screen whatever the clip's scale. The shadow's blur and drop are output px on purpose: the website's canvas does not scale them.
extension FrameRenderer {
    func framed(_ s: Shot, _ frame: ImageFrame, unit u: Double) -> [Step] {
        let r = s.rect, m = min(r.width, r.height)
        switch frame {
        case .rounded: return plate(s, radius: min(m * 0.08, 36 * u), border: max(2, 5 * u), InkColour(r: 1, g: 1, b: 1, a: 0.96), u)
        case .outline where s.clip.isVideo: return plate(s, radius: min(m * 0.05, 22 * u), border: max(3, 9 * u), .white, u)
        case .outline: return cutOut(s, border: max(3, 9 * u), u)
        case .shadow:
            let shade = shadow(s, u, around: r) { p, m in p.quad(.picture, s.rect, m, shape: ShapeData(.box(s.rect)), picture: s.picture, textures: s.textures) }
            return [shade, picture(s, .box(r))]
        case .circle:
            let disc = m / 2 + max(3, 8 * u)
            let box = CGRect(x: -disc, y: -disc, width: disc * 2, height: disc * 2)
            let edge = ShapeData.Edge.circle(box, disc)
            return [solid(s, box, edge, .white, u, shade: true), solid(s, box, edge, .white, u)].compactMap { $0 } + [picture(s, .circle(r, m / 2))]
        case .polaroid:
            let p = m * 0.06
            let box = CGRect(x: r.minX - p, y: r.minY - p, width: r.width + p * 2, height: r.height + p * 4.2)
            let paper = InkColour("#fbfbf8")!
            return [solid(s, box, .box(box), paper, u, shade: true), solid(s, box, .box(box), paper, u)].compactMap { $0 } + [picture(s, .box(r))]
        case .torn:
            let p = m * 0.05, amp = max(2, m * 0.012)
            let outer = torn(r.insetBy(dx: -p, dy: -p), amp, s.clip.id), inner = torn(r, amp * 0.7, s.clip.id + "i")
            let paper = InkColour("#f7f4ee")!
            let sheet = [solid(s, outer.box, .cut(outer.box), paper, u, cut: outer.mask, shade: true), solid(s, outer.box, .cut(outer.box), paper, u, cut: outer.mask)].compactMap { $0 }
            return sheet + [picture(s, .cut(inner.box), cut: inner.mask)]
        default: return [picture(s, .box(r))]
        }
    }

    private func plate(_ s: Shot, radius: Double, border: Double, _ colour: InkColour, _ u: Double) -> [Step] {
        let box = s.rect.insetBy(dx: -border, dy: -border)
        let edge = ShapeData.Edge.round(box, radius + border)
        return [solid(s, box, edge, colour, u, shade: true), solid(s, box, edge, colour, u)].compactMap { $0 } + [picture(s, .round(s.rect, radius))]
    }

    private func solid(_ s: Shot, _ box: CGRect, _ edge: ShapeData.Edge, _ colour: InkColour, _ u: Double, cut: MTLTexture? = nil, shade: Bool = false) -> Step? {
        if shade {
            return shadow(s, u, around: box) { p, m in p.quad(.solid, box, m, shape: ShapeData(edge, colour: InkColour(r: 0, g: 0, b: 0, a: colour.a)), textures: [nil, nil, nil, cut]) }
        }
        return Step { $0.quad(.solid, box, s.matrix, shape: ShapeData(edge, reveal: s.reveal, alpha: $1, colour: colour), textures: [nil, nil, nil, cut]) }
    }

    /// rgba(0,0,0,.32), blur 22, 9 down, straight down whatever the turn
    private func shadow(_ s: Shot, _ u: Double, around box: CGRect, _ paint: @escaping (Painter, CGAffineTransform) -> Void) -> Step {
        guard let l = blurred(11 * u, around: s.matrix.box(box), { paint($0, s.matrix) }) else { return Step { _, _ in } }
        let at = l.rect.offsetBy(dx: 0, dy: 9 * u)
        return Step(paint: { p, alpha in
            var shape = ShapeData(.none, reveal: s.reveal, alpha: alpha, colour: InkColour(r: 0, g: 0, b: 0, a: 0.32))
            shape.opt.z = 1
            p.quad(.layer, at, clip: s.matrix, shape: shape, textures: [l.texture], soft: false)
        }, scrap: l.texture)
    }

    // MARK: die-cut sticker

    /// The picture with a white border that follows its outline: stamped 24 times round a circle, then once on top.
    private func cutOut(_ s: Shot, border: Double, _ u: Double) -> [Step] {
        let r = s.rect, pad = (border + 2).rounded(.up)
        let box = r.insetBy(dx: -pad, dy: -pad)
        let q = [0.25, 0.5, 1].first { $0 >= s.matrix.across * 1.1 } ?? 1
        let full = min(1, 2048 / (max(box.width, box.height) * q)) * q
        var h = Hasher()
        h.combine("cut")
        h.combine(s.source.stamp)
        h.combine(s.clip.crop)
        h.combine(s.clip.flipH)
        h.combine(s.clip.flipV)
        for v in [r.width, r.height, border] { h.combine(Int(v.rounded())) }
        h.combine(full)
        if s.staged { h.combine(PictureGrade.hash(s.clip, at: t)) }
        let key = h.finalize()
        var plain = s.picture
        if !s.staged {
            plain.basic = SIMD4(1, 1, 1, 0)
            plain.tone = SIMD4(repeating: 0)
        }
        var made = drawn[key]
        if made == nil {
            close()
            let w = Int((box.width * full).rounded(.up)), ht = Int((box.height * full).rounded(.up))
            guard let t = kit.target(w, ht), let p = Painter(kit, buffer, t, view: .init(scale: full, dx: -box.minX, dy: -box.minY), clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else { return [] }
            for i in 0..<24 {
                let a = Double(i) / 24 * 2 * .pi
                var shape = ShapeData(.none, colour: .white)
                shape.opt.z = 1
                p.quad(.picture, r.offsetBy(dx: cos(a) * border, dy: sin(a) * border), shape: shape, picture: plain, textures: s.textures, soft: false)
            }
            p.quad(.picture, r, shape: ShapeData(.none), picture: plain, textures: s.textures, soft: false)
            p.end()
            drawn.set(key, t, bytes: w * ht * 4)
            made = t
        }
        guard let made else { return [] }
        var shot = s
        shot.rect = box
        shot.textures = [made]
        var data = PictureData()
        if !s.staged { data.basic = s.picture.basic }
        shot.picture = data
        let shade = shadow(s, u, around: box) { p, m in p.quad(.layer, box, m, shape: ShapeData(.none), textures: [made]) }
        return [shade, picture(shot, .none)]
    }

    // MARK: torn paper

    /// the same tear for the same clip on every device
    static func tear(_ seed: String) -> (Int) -> Double {
        var h = Int32(bitPattern: 2166136261)
        for c in seed.utf16 { h = (h ^ Int32(c)) &* 16777619 }
        let base = Double(h % 9973) * 0.137
        return { n in Ease.fract(sin(base + Double(n) * 12.9898) * 43758.5453) }
    }

    static func tornPath(_ r: CGRect, _ amp: Double, _ seed: String) -> CGPath {
        let rnd = tear(seed), step = max(6, amp * 1.6)
        var n = 0
        func jag() -> Double {
            defer { n += 1 }
            return (rnd(n) - 0.5) * 2 * amp
        }
        let path = CGMutablePath()
        let x = jag(), y = jag()
        path.move(to: CGPoint(x: r.minX + x, y: r.minY + y))
        var v = r.minX
        while v <= r.maxX { path.addLine(to: CGPoint(x: v, y: r.minY + jag())); v += step }
        v = r.minY
        while v <= r.maxY { path.addLine(to: CGPoint(x: r.maxX + jag(), y: v)); v += step }
        v = r.maxX
        while v >= r.minX { path.addLine(to: CGPoint(x: v, y: r.maxY + jag())); v -= step }
        v = r.maxY
        while v >= r.minY { path.addLine(to: CGPoint(x: r.minX + jag(), y: v)); v -= step }
        path.closeSubpath()
        return path
    }

    private func torn(_ r: CGRect, _ amp: Double, _ seed: String) -> (box: CGRect, mask: MTLTexture?) {
        let box = r.insetBy(dx: -amp - 2, dy: -amp - 2)
        var h = Hasher()
        h.combine("torn")
        h.combine(seed)
        for v in [r.width, r.height, amp] { h.combine(Int((v * 4).rounded())) }
        let key = h.finalize()
        if let hit = drawn[key] { return (box, hit) }
        let q = min(1, 1600 / max(box.width, box.height))
        guard let b = Bitmap(width: Int((box.width * q).rounded(.up)), height: Int((box.height * q).rounded(.up)), mask: true) else { return (box, nil) }
        b.context.scaleBy(x: q, y: q)
        b.context.translateBy(x: -box.minX, y: -box.minY)
        b.context.addPath(Self.tornPath(r, amp, seed))
        b.context.setFillColor(gray: 1, alpha: 1)
        b.context.fillPath()
        guard let t = kit.texture(b) else { return (box, nil) }
        drawn.set(key, t, bytes: b.width * b.height)
        return (box, t)
    }
}
