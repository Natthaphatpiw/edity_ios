import CoreGraphics
import CoreText
import Foundation
import Metal

// Letters as pictures. Stroke, fill and shadow are drawn by Core Graphics at the size they appear, kept, and laid on the frame as quads.
extension FrameRenderer {
    func text(_ c: Clip) {
        guard let st = c.style, let words = c.text else { return }
        let move = MoveState(c, at: t, W, H)
        let place = Keyframes.place(c, at: t - c.start)
        // half a px steps: the letters glide apart without a new picture for every frame
        let tracking = (move.extraTracking * 4).rounded() / 4
        let layout = self.layout(words, st, c.highlights ?? [], tracking)
        let centre = CGPoint(x: place.x * W + move.dx, y: place.y * H + move.dy)
        let s = place.scale * move.scale
        let m = CGAffineTransform.identity.translatedBy(x: centre.x, y: centre.y).rotated(by: (place.rotation + move.rot) * .pi / 180).scaledBy(x: s * move.scaleX * k, y: s * move.scaleY * k)
        add(LayerBox(id: c.id, centre: centre, size: CGSize(width: layout.box.width * s * k, height: layout.box.height * s * k), rotation: place.rotation))
        let alpha = (place.opacity * move.alpha).clamped(0...1)
        guard alpha > 0, abs(m.a * m.d - m.b * m.c) > 1e-9 else { return }

        var reveal: CGRect?
        let w = layout.width + layout.pad * 2, h = layout.height + layout.pad * 2
        if move.wipe < 1 { reveal = CGRect(x: -w / 2, y: -h / 2, width: w * move.wipe, height: h) } else if move.split < 1 { reveal = CGRect(x: -w * move.split / 2, y: -h / 2, width: w * move.split, height: h) }

        let still = Keyframes.has(c, "scale") ? Self.stepped(place.scale) : place.scale
        let paint = TextPaint(renderer: self, layout: layout, move: move, matrix: m, reveal: reveal, alpha: alpha, scale: max(0.02, still) * k, turn: Keyframes.has(c, "rotation") ? 0 : place.rotation)
        let quads = paint.quads()
        let sigma = move.blur * k
        if sigma > 0.3 {
            let reach = st.strokeWidth + (st.shadow ? 30 : 0) + 40
            let around = m.box(CGRect(x: -w / 2, y: -h / 2, width: w, height: h).insetBy(dx: -reach, dy: -reach - layout.box.height))
            guard let l = blurred(sigma, around: around, { p in quads.forEach { $0(p) } }) else { return }
            sheet?.quad(.layer, l.rect, clip: m, shape: ShapeData(.none, reveal: reveal), textures: [l.texture], soft: false)
            pool.give(l.texture)
        } else if let sheet { quads.forEach { $0(sheet) } }
    }

    /// sizes a quarter of an octave apart, always at least as large as asked
    static func stepped(_ v: Double) -> Double { pow(2, (log2(max(0.02, v)) * 4).rounded(.up) / 4) }

    func layout(_ text: String, _ st: TextStyle, _ highlights: [String], _ tracking: Double) -> TextLayout {
        var h = Hasher()
        h.combine(text)
        h.combine(st)
        h.combine(highlights)
        h.combine(W / k)
        h.combine(tracking)
        let key = h.finalize()
        if let hit = texts[key] { return hit }
        let made = TextLayout(text, st, highlights: highlights, frame: W / k, tracking: tracking)
        texts.set(key, made, bytes: 2000 + text.utf16.count * 400)
        return made
    }

    // MARK: sticker

    func sticker(_ c: Clip) {
        guard let emoji = c.emoji, !emoji.isEmpty else { return }
        let move = MoveState(c, at: t, W, H)
        let place = Keyframes.place(c, at: t - c.start)
        let size = c.stickerSize * k
        let centre = CGPoint(x: place.x * W + move.dx, y: place.y * H + move.dy)
        let s = place.scale * move.scale
        add(LayerBox(id: c.id, centre: centre, size: CGSize(width: size * 1.2 * s, height: size * 1.2 * s), rotation: place.rotation))
        let alpha = (place.opacity * move.alpha).clamped(0...1)
        guard alpha > 0, s > 0.001, let (art, box) = emojiArt(emoji, px: size * Self.stepped(place.scale)) else { return }
        let m = CGAffineTransform.identity.translatedBy(x: centre.x, y: centre.y).rotated(by: (place.rotation + move.rot) * .pi / 180).scaledBy(x: s * size, y: s * size)
        let sigma = move.blur * k
        let paint = { (p: Painter) in p.quad(.layer, box, m, shape: ShapeData(.none, alpha: alpha), textures: [art]) }
        if sigma > 0.3 {
            guard let l = blurred(sigma, around: m.box(box), paint) else { return }
            sheet?.quad(.layer, l.rect, textures: [l.texture], soft: false)
            pool.give(l.texture)
        } else if let sheet { paint(sheet) }
    }

    /// The system's own emoji. The box is in shares of the letter size, around the middle of the line.
    func emojiArt(_ text: String, px: Double) -> (MTLTexture, CGRect)? {
        let size = px.clamped(16...1024).rounded(.up)
        let font = CTFontCreateWithName("AppleColorEmoji" as CFString, size, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
        let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        guard width > 0 else { return nil }
        let w = Int(width.rounded(.up)) + 8, h = Int((size * 1.5).rounded(.up))
        let box = CGRect(x: -Double(w) / 2 / size, y: -Double(h) / 2 / size, width: Double(w) / size, height: Double(h) / size)
        var hash = Hasher()
        hash.combine("emoji")
        hash.combine(text)
        hash.combine(size)
        let key = hash.finalize()
        if let hit = drawn[key] { return (hit, box) }
        guard let b = Bitmap(width: w, height: h) else { return nil }
        let g = b.context
        g.translateBy(x: (CGFloat(w) - width) / 2, y: CGFloat(h) / 2 + VideoFonts.drop(font))
        g.scaleBy(x: 1, y: -1)
        g.textPosition = .zero
        CTLineDraw(line, g)
        guard let t = kit.texture(b, levels: true) else { return nil }
        drawn.set(key, t, bytes: w * h * 4)
        return (t, box)
    }
}

/// Turns a laid-out text at one moment into quads.
private struct TextPaint {
    let renderer: FrameRenderer
    let layout: TextLayout
    let move: MoveState
    let matrix: CGAffineTransform
    let reveal: CGRect?
    let alpha: Double
    /// px of the picture per px at 1080
    let scale: Double
    /// degrees the clip rests at: shadows fall straight down in the frame, not along the text
    let turn: Double

    typealias Draw = (Painter) -> Void
    private var st: TextStyle { layout.style }

    private enum Part: Int { case all, stroke, fill, mask }
    private enum Mode { case letter, word, wave }
    private var mode: Mode? { move.wave < 1 ? .wave : move.letterPop < 1 ? .letter : move.wordPop < 1 ? .word : nil }

    func quads() -> [Draw] {
        var out: [Draw] = []
        let unit = matrix
        func shape(_ e: ShapeData.Edge, _ a: Double, _ c: InkColour?) -> ShapeData { ShapeData(e, reveal: reveal, alpha: a, colour: c) }

        if let back = InkColour(st.background), layout.arc == 0 {
            for l in layout.lines where !l.isBlank {
                let box = CGRect(x: l.x - layout.pad, y: l.y - l.height / 2 - layout.pad * 0.35, width: l.width + layout.pad * 2, height: l.height + layout.pad * 0.7)
                let s = shape(.round(box, st.backgroundRadius), alpha, back)
                out.append { $0.quad(.solid, box, unit, shape: s) }
            }
        }
        if let mode { out += pieces(mode) } else {
            let shown = move.reveal < 1 ? Int((Double(layout.letters) * move.reveal).rounded(.down)) : nil
            if shown != 0 { out += block(shown) }
        }
        out += underline()
        return out
    }

    private func block(_ shown: Int?) -> [Draw] {
        var out: [Draw] = []
        func lay(_ part: Part, _ a: Double, dx: CGFloat = 0, tint: InkColour? = nil) {
            guard let (tex, box) = art(part, nil, shown) else { return }
            var s = ShapeData(.none, reveal: reveal, alpha: a, colour: tint)
            if tint != nil { s.opt.z = 1 }
            let at = box.offsetBy(dx: dx, dy: 0), m = matrix
            out.append { $0.quad(.layer, at, m, shape: s, textures: [tex], soft: false) }
        }
        if move.glitch > 0.05 {
            lay(.mask, alpha * 0.55, dx: -move.glitch * 10, tint: InkColour("#00f0ff"))
            lay(.mask, alpha * 0.55, dx: move.glitch * 10, tint: InkColour("#ff2a85"))
        }
        // see-through letters show their stroke under the fill, so the two are laid apart
        if alpha < 0.999, st.strokeWidth > 0 {
            lay(.stroke, alpha)
            lay(.fill, alpha)
        } else { lay(.all, alpha) }
        return out
    }

    /// letter by letter, word by word or in a wave
    private func pieces(_ mode: Mode) -> [Draw] {
        var out: [Draw] = []
        let p = mode == .wave ? move.wave : mode == .letter ? move.letterPop : move.wordPop
        let stagger = mode == .word ? 0.55 : mode == .wave ? 0.52 : 0.62
        var units: [(Int, Range<Int>)] = [], n = 0
        for (i, l) in layout.lines.enumerated() {
            if mode != .word {
                units += l.letters.indices.map { (i, $0..<$0 + 1) }
                n += l.letters.count
                continue
            }
            var at = 0, edges: Set<Int> = []
            for w in TextLayout.words(l.text) {
                at += w.utf16.count
                edges.insert(at)
                n += 1
            }
            var from = 0
            for j in l.letters.indices where edges.contains(l.letters[j].end) || j == l.letters.count - 1 || l.letters[j].lit != l.letters[j + 1].lit {
                units.append((i, from..<j + 1))
                from = j + 1
            }
        }
        let rad = abs(layout.arc) * .pi / 180
        for (i, unit) in units.enumerated() {
            let from = n > 1 ? Double(i) / Double(n - 1) * stagger : 0
            let lp = ((p - from) / max(0.08, 1 - stagger)).clamped(0...1)
            guard lp > 0.01 else { continue }
            let size = mode == .wave ? 0.72 + 0.28 * Ease.out(lp) : max(0.05, 0.25 + 0.75 * Ease.outBack(lp))
            let a = alpha * min(1, lp * (mode == .wave ? 2.8 : 2.6))
            let dy = mode == .wave ? (1 - Ease.out(lp)) * 18 - sin(lp * .pi) * 26 : 0
            let line = layout.lines[unit.0], letters = line.letters[unit.1]
            guard let first = letters.first, let last = letters.last else { continue }
            let mid = (first.x + last.x + last.width) / 2
            var m = matrix
            if rad > 0 {
                let r = line.width / rad, phi = (mid - line.width / 2) / r, sign: CGFloat = layout.arc > 0 ? 1 : -1
                m = m.translatedBy(x: r * sin(phi), y: line.y + sign * (r * (1 - cos(phi)) - r * (1 - cos(rad / 2)) / 2)).rotated(by: sign * phi).translatedBy(x: 0, y: dy)
            } else { m = m.translatedBy(x: line.x + mid, y: line.y + dy) }
            m = m.scaledBy(x: size, y: size)
            func lay(_ part: Part, _ a: Double, dx: CGFloat = 0, tint: InkColour? = nil) {
                guard let (tex, box) = art(part, unit, nil) else { return }
                var s = ShapeData(.none, reveal: reveal, alpha: a, colour: tint)
                if tint != nil { s.opt.z = 1 }
                let at = box.offsetBy(dx: dx, dy: 0), clip = matrix, place = m
                out.append { $0.quad(.layer, at, place, clip: clip, shape: s, textures: [tex], soft: false) }
            }
            if a < 0.999, st.strokeWidth > 0 {
                lay(.stroke, a)
                lay(.fill, a)
            } else { lay(.all, a) }
        }
        return out
    }

    private func underline() -> [Draw] {
        guard st.underline == true, layout.arc == 0, let last = layout.lines.last, let colour = InkColour(st.color) else { return [] }
        let p = mode == .wave ? move.wave : mode == .letter ? move.letterPop : move.wordPop
        let grow = min(move.reveal, mode == nil ? 1 : min(1, p * 1.15))
        guard grow > 0.02 else { return [] }
        let box = CGRect(x: last.x, y: layout.height / 2 - last.height / 2 + last.size * 0.62, width: last.width * grow, height: max(1.5, last.size * 0.05))
        let m = matrix
        var out: [Draw] = []
        if st.strokeWidth > 0, InkColour(st.background) == nil, let edge = InkColour(st.strokeColor) {
            let wide = box.insetBy(dx: -st.strokeWidth / 2, dy: -st.strokeWidth / 2)
            let s = ShapeData(.box(wide), reveal: reveal, alpha: alpha, colour: edge)
            out.append { $0.quad(.solid, wide, m, shape: s) }
        }
        let s = ShapeData(.box(box), reveal: reveal, alpha: alpha, colour: colour)
        out.append { $0.quad(.solid, box, m, shape: s) }
        return out
    }

    // MARK: drawing the letters

    /// A picture of some of the letters, around the middle of the block, or of the unit itself when one is given.
    private func art(_ part: Part, _ unit: (Int, Range<Int>)?, _ shown: Int?) -> (MTLTexture, CGRect)? {
        let shadow = st.shadow && part != .mask
        let reach = st.strokeWidth + 4 + layout.style.size * 0.45
        // shadows keep their px in the frame, whatever the clip's scale
        let k = renderer.k
        let fall = shadow ? 25 * k / scale : 0
        var box: CGRect
        if let unit {
            let l = layout.lines[unit.0], letters = l.letters[unit.1]
            guard let a = letters.first, let z = letters.last else { return nil }
            let w = z.x + z.width - a.x
            box = CGRect(x: -w / 2, y: -l.size * 0.9, width: w, height: l.size * 1.8)
        } else {
            let b = layout.box
            box = CGRect(x: -b.width / 2, y: -b.height / 2, width: b.width, height: b.height)
            if layout.arc != 0 { box = box.insetBy(dx: 0, dy: -layout.style.size / 2) }
        }
        box = box.insetBy(dx: -reach - fall, dy: -reach - fall)
        let q = min(scale, 4000 / max(box.width, box.height))
        let w = Int((box.width * q).rounded(.up)), h = Int((box.height * q).rounded(.up))
        guard w > 0, h > 0 else { return nil }
        let rect = CGRect(x: box.minX, y: box.minY, width: Double(w) / q, height: Double(h) / q)

        var hash = Hasher()
        hash.combine(ObjectIdentifier(layout))
        hash.combine(part)
        hash.combine(unit?.0)
        hash.combine(unit?.1)
        hash.combine(shown)
        hash.combine(Int(q * 4096))
        hash.combine(shadow ? Int(turn * 8) : 0)
        let key = hash.finalize()
        if let hit = renderer.drawn[key] { return (hit, rect) }
        guard let b = Bitmap(width: w, height: h) else { return nil }
        b.context.scaleBy(x: q, y: q)
        b.context.translateBy(x: -box.minX, y: -box.minY)
        write(b.context, part, unit, shown, q: q)
        guard let t = renderer.kit.texture(b) else { return nil }
        renderer.drawn.set(key, t, bytes: w * h * 4)
        return (t, rect)
    }

    private func write(_ g: CGContext, _ part: Part, _ unit: (Int, Range<Int>)?, _ shown: Int?, q: Double) {
        var left = shown ?? .max
        for (i, l) in layout.lines.enumerated() where unit == nil || unit!.0 == i {
            var range = unit?.1 ?? l.letters.indices
            if shown != nil {
                range = range.prefix(max(0, left))
                left -= l.letters.count
            }
            // a run is a stretch of plain or highlighted letters; runs are finished one after another
            var from = range.lowerBound
            while from < range.upperBound {
                var to = from + 1
                while to < range.upperBound, l.letters[to].lit == l.letters[from].lit, layout.arc == 0 { to += 1 }
                draw(g, l, from..<to, part, unit, q: q)
                from = to
            }
        }
    }

    private func draw(_ g: CGContext, _ l: TextLayout.Line, _ range: Range<Int>, _ part: Part, _ unit: (Int, Range<Int>)?, q: Double) {
        let path = CGMutablePath()
        var emoji: [(CTFont, CGGlyph, CGPoint)] = []
        g.saveGState()
        defer { g.restoreGState() }
        var origin = CGPoint(x: l.x, y: l.y + l.drop)
        if let unit {
            let letters = l.letters[unit.1]
            origin = CGPoint(x: -(letters.first!.x + letters.last!.x + letters.last!.width) / 2, y: l.drop)
        } else if layout.arc != 0 {
            let c = l.letters[range.lowerBound]
            let rad = abs(layout.arc) * .pi / 180, r = l.width / rad, sign: CGFloat = layout.arc > 0 ? 1 : -1
            let phi = (c.x + c.width / 2 - l.width / 2) / r
            g.translateBy(x: r * sin(phi), y: l.y + sign * (r * (1 - cos(phi)) - r * (1 - cos(rad / 2)) / 2))
            g.rotate(by: sign * phi)
            origin = CGPoint(x: -c.x - c.width / 2, y: l.drop)
        }
        if st.italic { g.concatenate(CGAffineTransform(a: 1, b: 0, c: -0.25, d: 1, tx: origin.y * 0.25, ty: 0)) }
        for c in l.letters[range] {
            path.addPath(c.shape, transform: CGAffineTransform(translationX: origin.x + c.x, y: origin.y))
            for (f, glyph, p) in c.emoji { emoji.append((f, glyph, CGPoint(x: origin.x + c.x + p.x, y: origin.y - p.y))) }
        }
        let lit = l.letters[range.lowerBound].lit
        let ink = part == .mask ? .white : InkColour(lit ? st.highlightColor : st.color) ?? .white
        let stroke = st.strokeWidth * l.scale
        let k = renderer.k

        /// straight down in the frame: turned back by the clip's own angle. Core Graphics counts shadows in px of the picture, y up.
        func shade(_ a: Double, _ blur: Double) {
            guard st.shadow, part != .mask else { return }
            let f = q / scale, rad = turn * .pi / 180
            g.setShadow(offset: CGSize(width: sin(rad) * 4 * k * f, height: -cos(rad) * 4 * k * f), blur: blur * k * f, color: InkColour(r: 0, g: 0, b: 0, a: a).cg)
        }
        g.setLineJoin(.round)
        if stroke > 0, part == .all || part == .stroke {
            g.saveGState()
            shade(0.48, 12)
            g.setStrokeColor((InkColour(st.strokeColor) ?? .black).cg)
            g.setLineWidth(stroke * 2 + l.extra)
            g.addPath(path)
            g.strokePath()
            g.restoreGState()
        }
        guard part != .stroke else { return }
        g.saveGState()
        if stroke <= 0 { shade(0.58, 14) }
        g.beginTransparencyLayer(auxiliaryInfo: nil)
        g.setFillColor(ink.cg)
        g.addPath(path)
        g.fillPath()
        if l.extra > 0 {
            g.setStrokeColor(ink.cg)
            g.setLineWidth(l.extra)
            g.addPath(path)
            g.strokePath()
        }
        for (f, glyph, p) in emoji {
            g.saveGState()
            g.translateBy(x: p.x, y: p.y)
            g.scaleBy(x: 1, y: -1)
            g.textMatrix = .identity
            var one = glyph, zero = CGPoint.zero
            CTFontDrawGlyphs(f, &one, &zero, 1, g)
            g.restoreGState()
        }
        g.endTransparencyLayer()
        g.restoreGState()
    }
}
