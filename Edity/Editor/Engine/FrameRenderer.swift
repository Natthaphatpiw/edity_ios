import CoreGraphics
import CoreVideo
import Metal
import simd

/// Draws a project at a moment. The player and the export both call this and nothing else draws a frame, so what is seen is what is saved.
/// One renderer belongs to one queue at a time.
final class FrameRenderer {
    let kit: RenderKit
    let pool: TexturePool
    let frames: FrameTextures
    /// text, stickers, cut-outs and torn paper, drawn once and used until they change
    let drawn = Keep<MTLTexture>(bytes: PictureRoom.here.drawn)
    let texts = Keep<TextLayout>(bytes: 4 << 20)

    // the frame being drawn
    private(set) var W = 0.0, H = 0.0, k = 1.0, t = 0.0
    private(set) var buffer: MTLCommandBuffer!
    private var canvas: MTLTexture!
    private var open: Painter?
    private(set) var boxes: [LayerBox] = []
    private var held: [Any] = []

    init?(_ kit: RenderKit? = .shared) {
        guard let kit else { return nil }
        (self.kit, pool, frames) = (kit, TexturePool(kit), FrameTextures(kit))
    }

    /// The finished frame stays valid until it is given back with `done`. Work is written into `buffer`; the caller commits it.
    func draw(_ p: Project, at time: Double, size: CGSize, from sources: FrameSources, into buffer: MTLCommandBuffer, watermark: String? = nil) -> MTLTexture? {
        let w = Int(size.width), h = Int(size.height)
        guard w > 1, h > 1, let canvas = pool.take(w, h) else { return nil }
        (W, H, t, self.buffer, self.canvas) = (Double(w), Double(h), time, buffer, canvas)
        k = min(W, H) / 1080
        drawn.next()
        boxes = []
        held = []
        open = Painter(kit, buffer, canvas, clear: p.background == "blur" ? .black : InkColour(p.background) ?? .black)

        let rows = Dictionary(p.tracks.enumerated().map { ($1.id, $0) }) { a, _ in a }
        let main = p.main.id
        let now = p.clips.enumerated().filter { _, c in
            !c.isAudio && c.start <= time && time < c.end && !(rows[c.trackId].map { p.tracks[$0].hidden } ?? false)
        }.sorted { a, b in
            let (ra, rb) = (rows[a.element.trackId] ?? 0, rows[b.element.trackId] ?? 0)
            return ra == rb ? a.offset < b.offset : ra > rb
        }
        let cuts = Cuts(p)
        func picture(_ c: Clip) -> PictureSource? {
            guard let a = p.asset(c.assetId), let src = c.isVideo ? sources.video(c, a, at: c.sourceTime(time)) : sources.image(a) else { return nil }
            held.append(contentsOf: src.hold)
            return src
        }
        for (_, c) in now {
            switch c.type {
            case "video", "image":
                guard let src = picture(c) else { continue }
                if let at = Cuts.progress(c, at: time), let type = c.transition?.type {
                    // the clip going out is past its end: its footage goes on, or its last frame holds
                    let a = cuts.out[c.id].flatMap { a in picture(a).map { (a, $0) } }
                    cut(p, type, at, from: a, to: (c, src), onMain: c.trackId == main)
                } else { media(p, c, src, onMain: c.trackId == main) }
            case "text": text(c)
            case "sticker": sticker(c)
            case "effect": effect(c)
            default: break
            }
        }
        if let watermark { self.watermark(watermark) }
        close()
        let keep = held
        buffer.addCompletedHandler { _ in _ = keep.count }
        held = []
        pool.trim()
        return self.canvas
    }

    func done(_ canvas: MTLTexture) { pool.give(canvas) }

    // MARK: passes

    func close() {
        open?.end()
        open = nil
    }

    /// the frame, ready for the next quad
    var sheet: Painter? {
        if open == nil { open = Painter(kit, buffer, canvas) }
        return open
    }

    var frameRect: CGRect { CGRect(x: 0, y: 0, width: W, height: H) }

    struct Layer {
        var texture: MTLTexture
        var rect: CGRect
        var uv = CGRect(x: 0, y: 0, width: 1, height: 1)
    }

    /// Draws on an empty sheet and blurs it (`sigma` in output px). Nothing is held at the edges: a blurred picture fades out there, as on the website.
    func blurred(_ sigma: Double, around box: CGRect, _ paint: (Painter) -> Void) -> Layer? {
        close()
        let reach = (3 * sigma).rounded(.up) + 2
        let area = box.insetBy(dx: -reach, dy: -reach).intersection(frameRect.insetBy(dx: -reach * 2, dy: -reach * 2))
        guard !area.isNull, area.width >= 1, area.height >= 1 else { return nil }
        var f = sigma >= 8 ? 0.5 : 1.0
        func even(_ v: Double) -> Int { max(8, Int((v / 8).rounded(.up)) * 8) }
        var w = even(area.width * f), h = even(area.height * f)
        let x = area.minX.rounded(.down), y = area.minY.rounded(.down)
        let rect = CGRect(x: x, y: y, width: Double(w) / f, height: Double(h) / f)
        guard var sheet = pool.take(w, h), let p = Painter(kit, buffer, sheet, view: .init(scale: f, dx: -x, dy: -y), clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else { return nil }
        paint(p)
        p.end()
        func pass(_ pipe: RenderKit.Pipe, _ data: PassData, _ w: Int, _ h: Int) -> Bool {
            guard let next = pool.take(w, h), let p = Painter(kit, buffer, next, keep: false) else { return false }
            p.full(pipe, data, textures: [sheet])
            p.end()
            pool.give(sheet)
            sheet = next
            return true
        }
        while sigma * f > 4, w >= 16, h >= 16 {
            w /= 2
            h /= 2
            f /= 2
            guard pass(.copy, PassData(), w, h) else { return nil }
        }
        let s = sigma * f, taps = (3 * s).rounded(.up)
        guard pass(.blur, PassData(a: SIMD4(1 / Double(w), 0, s, taps)), w, h), pass(.blur, PassData(a: SIMD4(0, 1 / Double(h), s, taps)), w, h) else { return nil }
        return Layer(texture: sheet, rect: rect)
    }

    struct Step {
        var paint: (Painter, Double) -> Void
        var scrap: MTLTexture?
    }

    /// Lays the parts of a clip on the frame, each mixed with what is under it when the clip has a blend mode.
    func lay(_ steps: [Step], alpha: Double, blend: BlendMode) {
        let mode = Self.modes[blend] ?? 0
        guard mode > 0 else {
            if let sheet { steps.forEach { $0.paint(sheet, alpha) } }
            steps.forEach { pool.give($0.scrap) }
            return
        }
        for s in steps {
            close()
            guard let layer = pool.take(Int(W), Int(H)), let p = Painter(kit, buffer, layer, clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else { continue }
            s.paint(p, 1)
            p.end()
            redraw(.blend, PassData(a: SIMD4(Double(mode), alpha, 1, 0)), with: layer)
            pool.give(layer)
            pool.give(s.scrap)
        }
    }

    static let modes: [BlendMode: Int] = [.screen: 1, .lighten: 2, .multiply: 3, .darken: 4, .overlay: 5, .softLight: 6, .hardLight: 7, .difference: 8]

    /// the whole frame goes through one pass and comes out as the new frame
    func redraw(_ pipe: RenderKit.Pipe, _ data: PassData, with layer: MTLTexture? = nil) {
        close()
        guard let next = pool.take(Int(W), Int(H)), let p = Painter(kit, buffer, next, keep: false) else { return }
        p.full(pipe, data, textures: [canvas, layer])
        p.end()
        pool.give(canvas)
        canvas = next
    }

    /// the frame again, moved or scaled, over black
    func redraw(_ m: CGAffineTransform) {
        close()
        guard let next = pool.take(Int(W), Int(H)), let p = Painter(kit, buffer, next, clear: .black) else { return }
        p.quad(.layer, frameRect, m, textures: [canvas], soft: false)
        p.end()
        pool.give(canvas)
        canvas = next
    }

    /// the frame as it is now, as a picture to draw from
    var current: MTLTexture { canvas }
    func add(_ box: LayerBox) { boxes.append(box) }

    func swap(_ next: MTLTexture) {
        pool.give(canvas)
        canvas = next
    }

    // MARK: one video or picture

    /// `plain`: drawn on a layer of its own for a transition, so its blend mode waits until the layer is put down.
    /// `at`: the moment its animation, keys and zoom are read at (a clip going out is past its end and holds its last pose).
    private func media(_ p: Project, _ c: Clip, _ src: PictureSource, onMain: Bool, plain: Bool = false, at: Double? = nil) {
        let te = at ?? t
        let move = MoveState(c, at: te, W, H)
        let place = Keyframes.place(c, at: te - c.start)
        let zoom = ZoomKey.at(c.zoom, te - c.start)
        let frame: ImageFrame = onMain ? .none : c.frame ?? .none
        let framed = frame != .none

        // the part of the picture left after the crop, as shares of it
        let cut = c.crop ?? CropRect()
        let left = cut.left.clamped(0...1), top = cut.top.clamped(0...1)
        let cw = max(0.05, 1 - left - cut.right.clamped(0...1)), ch = max(0.05, 1 - top - cut.bottom.clamped(0...1))
        let crop = CGRect(x: min(left, 1 - cw), y: min(top, 1 - ch), width: cw, height: ch)
        let sw = src.size.width * cw, sh = src.size.height * ch
        guard sw > 0, sh > 0 else { return }
        let cover = max(W / sw, H / sh)
        let fit = c.covers ? cover : min(W / sw, H / sh)
        let w = sw * fit, h = sh * fit
        let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)

        var bare = src.data
        bare.crop = SIMD4(crop)
        bare.size = SIMD4(w, h, 1 / 1080, src.size.width / src.size.height / 1080)
        if c.flipH == true { bare.uvo.z = 1 }
        if c.flipV == true { bare.uvo.w = 1 }
        var pic = bare
        let onScreen = min(sw, max(16, w * place.scale * move.scale * (zoom?.scale ?? 1)))
        PictureGrade.apply(c, framed: framed, at: t, size: CGSize(width: onScreen, height: onScreen * sh / sw), to: &pic)
        let staged = PictureGrade.isStaged(c)
        let curve = pic.flags.x > 0 ? self.curve(c.look.curve) : nil
        let textures: [MTLTexture?] = [src.planes[0], src.planes.count > 1 ? src.planes[1] : nil, curve]

        if onMain, !c.covers, p.background == "blur" {
            let bw = sw * cover + 40 * k, bh = sh * cover + 40 * k
            let back = CGRect(x: (W - sw * cover) / 2 - 20 * k, y: (H - sh * cover) / 2 - 20 * k, width: bw, height: bh)
            if let l = blurred(30 * k, around: back, { $0.quad(.picture, back, shape: ShapeData(.none), picture: staged ? pic : bare, textures: textures, soft: false) }) {
                var s = ShapeData(.none)
                s.opt.y = 0.75
                sheet?.quad(.layer, l.rect, shape: s, textures: [l.texture], soft: false)
                pool.give(l.texture)
            }
        }

        let alpha = (place.opacity * move.alpha).clamped(0...1)
        let centre = CGPoint(x: place.x * W + move.dx, y: place.y * H + move.dy)
        var m = CGAffineTransform.identity
        if let z = zoom, z.scale != 1 { m = m.translatedBy(x: z.x * W, y: z.y * H).scaledBy(x: z.scale, y: z.scale).translatedBy(x: -z.x * W, y: -z.y * H) }
        let s = place.scale * move.scale
        m = m.translatedBy(x: centre.x, y: centre.y).rotated(by: (place.rotation + move.rot) * .pi / 180).scaledBy(x: s * move.scaleX, y: s * move.scaleY)

        var reveal: CGRect?
        let air = framed ? min(w, h) * 0.12 : 0
        if move.wipe < 1 { reveal = CGRect(x: -w / 2 - air, y: -h / 2 - air, width: (w + air * 2) * move.wipe, height: h + air * 4) } else if move.split < 1 {
            let part = (w + air * 2) * move.split
            reveal = CGRect(x: -part / 2, y: -h / 2 - air, width: part, height: h + air * 4)
        }

        if abs(m.a * m.d - m.b * m.c) > 1e-9, alpha > 0 {
            let sigma = (c.look.blur + move.blur) * k
            let shot = Shot(clip: c, source: src, rect: rect, matrix: m, reveal: reveal, picture: pic, textures: textures, sigma: sigma > 0.3 ? sigma : 0, staged: staged)
            lay(framed ? self.framed(shot, frame, unit: k / max(0.05, place.scale)) : [picture(shot, .box(rect))], alpha: alpha, blend: plain ? .normal : c.blending)
        }
        if move.flash > 0 { sheet?.fill(.white, move.flash) }
        if move.dark > 0 { sheet?.fill(.black, move.dark) }
        if at == nil { add(LayerBox(id: c.id, centre: centre, size: CGSize(width: min(w * s, W * 4), height: min(h * s, H * 4)), rotation: place.rotation)) }
    }

    // MARK: a cut with a transition

    /// What `paint` draws lands on an empty sheet of the whole frame instead of the frame.
    private func apart(_ paint: () -> Void) -> MTLTexture? {
        close()
        guard let layer = pool.take(Int(W), Int(H)), let pen = Painter(kit, buffer, layer, clear: InkColour(r: 0, g: 0, b: 0, a: 0)) else { return nil }
        let frame = canvas
        (canvas, open) = (layer, pen)
        paint()
        close()
        let made = canvas
        canvas = frame
        return made
    }

    /// A clip inside its transition: it, and the clip going out before it when there is one, are each drawn whole on a layer; the transition places the two.
    private func cut(_ p: Project, _ type: TransitionType, _ at: Double, from a: (Clip, PictureSource)?, to b: (Clip, PictureSource), onMain: Bool) {
        guard let lb = apart({ media(p, b.0, b.1, onMain: onMain, plain: true) }) else { return }
        let la = a.flatMap { a in apart { media(p, a.0, a.1, onMain: onMain, plain: true, at: a.0.end - 1e-4) } }
        // on the main row things turn around the middle of the frame, elsewhere around the clip coming in
        let pose = onMain ? nil : Keyframes.place(b.0, at: t - b.0.start)
        let pivot = CGPoint(x: (pose?.x ?? 0.5) * W, y: (pose?.y ?? 0.5) * H)
        for step in CutMix.steps(type, at, hasA: la != nil, W, H, pivot: pivot) {
            switch step {
            case .a(let place): if let la, let a { put(la, place, nil, pivot, a.0.blending) }
            case .b(let place, let only): put(lb, place, only, pivot, b.0.blending)
            case .fill(let white, let alpha): if alpha > 0.002 { sheet?.fill(white ? .white : .black, alpha.clamped(0...1)) }
            }
        }
        pool.give(lb)
        pool.give(la)
    }

    private func put(_ layer: MTLTexture, _ place: CutMix.Place, _ only: CutMix.Reveal?, _ pivot: CGPoint, _ blend: BlendMode) {
        let alpha = place.alpha.clamped(0...1)
        guard alpha > 0.002 else { return }
        let sigma = place.blur * k > 0.2 ? place.blur * k : 0
        // a blurred frame goes soft and see-through at its edges; a little extra size hides that
        let s = place.scale * (sigma > 0 ? 1 + sigma * 3 / min(W, H) : 1)
        var m = CGAffineTransform(translationX: place.dx, y: place.dy)
        if s != 1 || place.rot != 0 { m = m.translatedBy(x: pivot.x, y: pivot.y).rotated(by: place.rot * .pi / 180).scaledBy(x: s, y: s).translatedBy(x: -pivot.x, y: -pivot.y) }
        var edge = ShapeData.Edge.none, part: CGRect?
        switch only {
        case .rect(let r): part = r
        case .circle(let c, let r): edge = .circle(CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2), r)
        case nil: break
        }
        let whole = frameRect
        guard sigma > 0 else {
            return lay([Step { $0.quad(.layer, whole, m, clip: .identity, shape: ShapeData(edge, reveal: part, alpha: $1), textures: [layer], soft: false) }], alpha: alpha, blend: blend)
        }
        guard let soft = blurred(sigma, around: m.box(whole), { $0.quad(.layer, whole, m, textures: [layer], soft: false) }) else { return }
        lay([Step(paint: { $0.quad(.layer, soft.rect, shape: ShapeData(edge, reveal: part, alpha: $1), textures: [soft.texture], soft: false) }, scrap: soft.texture)], alpha: alpha, blend: blend)
    }

    /// everything the parts of one clip need to be drawn
    struct Shot {
        var clip: Clip
        var source: PictureSource
        var rect: CGRect
        var matrix: CGAffineTransform
        var reveal: CGRect?
        var picture: PictureData
        var textures: [MTLTexture?]
        /// output px, 0 = sharp
        var sigma: Double
        var staged: Bool
    }

    /// The picture inside an edge, blurred first when it has to be.
    func picture(_ s: Shot, _ edge: ShapeData.Edge, cut: MTLTexture? = nil) -> Step {
        guard s.sigma > 0 else {
            return Step { $0.quad(.picture, s.rect, s.matrix, shape: ShapeData(edge, reveal: s.reveal, alpha: $1), picture: s.picture, textures: s.textures + [cut]) }
        }
        let layer = blurred(s.sigma, around: s.matrix.box(s.rect)) { $0.quad(.picture, s.rect, s.matrix, shape: ShapeData(.box(s.rect)), picture: s.picture, textures: s.textures) }
        guard let layer else { return Step { _, _ in } }
        // a blurred picture spills over its own edge, but not over the edge of a frame
        var limit = edge
        if case .box = edge { limit = .none }
        return Step(paint: { $0.quad(.layer, layer.rect, clip: s.matrix, shape: ShapeData(limit, reveal: s.reveal, alpha: $1), textures: [layer.texture, nil, nil, cut], soft: false) }, scrap: layer.texture)
    }

    private func curve(_ points: [CurvePoint]?) -> MTLTexture? {
        var h = Hasher()
        h.combine("curve")
        h.combine(points)
        let key = h.finalize()
        if let hit = drawn[key] { return hit }
        guard let t = kit.table(ToneCurveMath.table(points)) else { return nil }
        drawn.set(key, t, bytes: 256)
        return t
    }
}
