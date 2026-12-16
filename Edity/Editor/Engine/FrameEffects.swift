import CoreGraphics
import CoreText
import Foundation
import Metal

// Effect rows change the finished frame under them, text included. The watermark lies over everything.
extension FrameRenderer {
    func effect(_ c: Clip) {
        let p = ((t - c.start) / max(0.01, c.duration)).clamped(0...1), I = c.strength
        switch c.effect {
        case .some(.flash): sheet?.fill(.white, (I * pow(1 - p, 1.5)).clamped(0...1))
        case .some(.vignette):
            sheet?.full(.edge, PassData(a: SIMD4(min(W, H) * 0.25, max(W, H) * 0.72, 0.85 * I, 0), b: SIMD4(W, H, 0, 0)))
        case .some(.shake):
            let amp = 0.025 * W * I
            redraw(CGAffineTransform.identity.translatedBy(x: Ease.noise(t * 31) * amp, y: Ease.noise(t * 37 + 3) * amp).about(W / 2, H / 2, 1.06))
        case .some(.zoomPulse): redraw(CGAffineTransform.identity.about(W / 2, H / 2, 1 + 0.15 * I * sin(.pi * p)))
        case .some(.blackWhite): redraw(.grey, PassData(a: SIMD4(I, 0, 0, 0)))
        case .some(.blur):
            guard let l = softened(24 * I * k) else { return }
            close()
            guard let next = pool.take(Int(W), Int(H)), let pen = Painter(kit, buffer, next, clear: .black) else { return }
            pen.quad(.layer, l.rect, textures: [l.texture], soft: false)
            pen.end()
            pool.give(l.texture)
            swap(next)
        case .some(.glow):
            guard let l = softened(18 * k) else { return }
            close()
            guard let layer = pool.take(Int(W), Int(H)), let pen = Painter(kit, buffer, layer, clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else { return }
            pen.quad(.layer, l.rect, textures: [l.texture], soft: false)
            pen.end()
            pool.give(l.texture)
            redraw(.blend, PassData(a: SIMD4(1, 0.55 * I, 1.1, 0)), with: layer)
            pool.give(layer)
        default: break
        }
    }

    /// the frame itself, blurred, fading out at its edges
    private func softened(_ sigma: Double) -> Layer? {
        guard sigma > 0.05 else { return nil }
        let now = current, whole = frameRect
        return blurred(max(0.3, sigma), around: whole) { $0.quad(.layer, whole, textures: [now], soft: false) }
    }

    /// Rows of the same words, turned and drifting slowly, so no cut or crop takes them out.
    func watermark(_ words: String) {
        let size = max(14, (min(W, H) * 0.04).rounded())
        let font = CTFontCreateWithName("NotoSansThai-Bold" as CFString, size, nil)
        let width = TextLayout.measure(words, font, 0)
        var h = Hasher()
        h.combine("mark")
        h.combine(words)
        h.combine(size)
        let edge = max(1.5, 0.09 * size), box = CGRect(x: -edge, y: -size, width: width + edge * 2, height: size * 2)
        func art(_ stroke: Bool) -> MTLTexture? {
            var key = h
            key.combine(stroke)
            let id = key.finalize()
            if let hit = drawn[id] { return hit }
            guard let b = Bitmap(width: Int(box.width.rounded(.up)), height: Int(box.height.rounded(.up))) else { return nil }
            let g = b.context
            g.translateBy(x: -box.minX, y: -box.minY + VideoFonts.drop(font))
            g.scaleBy(x: 1, y: -1)
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: words, attributes: [
                NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
            ]))
            g.setLineJoin(.round)
            g.setLineWidth(edge)
            g.setStrokeColor(InkColour(r: 0, g: 0, b: 0, a: 0.6).cg)
            g.setFillColor(InkColour.white.cg)
            g.setTextDrawingMode(stroke ? .stroke : .fill)
            g.textPosition = .zero
            CTLineDraw(line, g)
            guard let t = kit.texture(b) else { return nil }
            drawn.set(id, t, bytes: b.width * b.height * 4)
            return t
        }
        guard let under = art(true), let over = art(false), let sheet else { return }
        let stepX = width + 3.2 * size, stepY = 5.6 * size
        let far = hypot(W, H) / 2 + stepX
        let drift = (t * size * 0.7).truncatingRemainder(dividingBy: stepX)
        let m = CGAffineTransform.identity.translatedBy(x: W / 2, y: H / 2).rotated(by: -0.42)
        let place = CGRect(x: box.minX, y: box.minY, width: box.width.rounded(.up), height: box.height.rounded(.up))
        var row = -Int((far / stepY).rounded(.up)), n = 0
        while Double(row) * stepY <= far {
            var x = -(far / stepX).rounded(.up) * stepX - drift + (n % 2 == 1 ? stepX / 2 : 0)
            while x <= far {
                for art in [under, over] { sheet.quad(.layer, place.offsetBy(dx: x, dy: Double(row) * stepY), m, shape: ShapeData(.none, alpha: 0.26), textures: [art], soft: false) }
                x += stepX
            }
            row += 1
            n += 1
        }
    }
}

private extension CGAffineTransform {
    func about(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat) -> CGAffineTransform { translatedBy(x: x, y: y).scaledBy(x: s, y: s).translatedBy(x: -x, y: -y) }
}
