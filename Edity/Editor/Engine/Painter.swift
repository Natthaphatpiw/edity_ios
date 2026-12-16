import CoreGraphics
import Metal
import simd

/// One open pass: quads laid on a texture. `view` maps output px onto the texture, so a layer can be smaller than the frame or reach past its edges.
final class Painter {
    struct View {
        var scale = 1.0, dx = 0.0, dy = 0.0
    }

    private let kit: RenderKit
    private let encoder: MTLRenderCommandEncoder
    private let view: View
    private let size: CGSize

    init?(_ kit: RenderKit, _ buffer: MTLCommandBuffer, _ target: MTLTexture, view: View = View(), clear: InkColour? = nil, keep: Bool = true) {
        let d = MTLRenderPassDescriptor()
        let c = d.colorAttachments[0]!
        c.texture = target
        c.storeAction = .store
        if let clear {
            c.loadAction = .clear
            c.clearColor = MTLClearColor(red: clear.r * clear.a, green: clear.g * clear.a, blue: clear.b * clear.a, alpha: clear.a)
        } else { c.loadAction = keep ? .load : .dontCare }
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: d) else { return nil }
        (self.kit, self.encoder, self.view, size) = (kit, encoder, view, CGSize(width: target.width, height: target.height))
    }

    func end() { encoder.endEncoding() }

    /// `matrix` turns the quad's own units into output px; `clip` turns the clip's units into output px, where the shape is measured.
    func quad(_ pipe: RenderKit.Pipe, _ rect: CGRect, _ matrix: CGAffineTransform = .identity, clip: CGAffineTransform? = nil, shape: ShapeData = ShapeData(), picture: PictureData? = nil,
              uv: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), textures: [MTLTexture?] = [], soft: Bool = true) {
        guard rect.width > 0, rect.height > 0 else { return }
        let inverse = (clip ?? matrix).inverted()
        let reach = soft ? 1 / max(1e-4, min(matrix.across, matrix.down)) : 0
        var q = QuadData(rect: SIMD4(rect), m: SIMD4(matrix.a, matrix.b, matrix.c, matrix.d), o: SIMD4(matrix.tx, matrix.ty, view.scale, reach),
                         v: SIMD4(view.dx, view.dy, size.width, size.height), im: SIMD4(inverse.a, inverse.b, inverse.c, inverse.d), io: SIMD4(inverse.tx, inverse.ty, 0, 0), uv: SIMD4(uv))
        var s = shape
        let m = clip ?? matrix
        s.px.x = Float(m.across * view.scale)
        s.px.y = Float(m.down * view.scale)
        encoder.setRenderPipelineState(kit.state(pipe))
        encoder.setVertexBytes(&q, length: MemoryLayout<QuadData>.stride, index: 0)
        encoder.setFragmentBytes(&s, length: MemoryLayout<ShapeData>.stride, index: 0)
        if var picture { encoder.setFragmentBytes(&picture, length: MemoryLayout<PictureData>.stride, index: 1) }
        for (i, t) in textures.enumerated() where t != nil { encoder.setFragmentTexture(t, index: i) }
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }

    /// the whole texture in one go
    func full(_ pipe: RenderKit.Pipe, _ pass: PassData = PassData(), textures: [MTLTexture?] = []) {
        var q = QuadData(rect: SIMD4(0, 0, 1, 1), m: SIMD4(size.width, 0, 0, size.height), o: SIMD4(0, 0, 1, 0), v: SIMD4(0, 0, size.width, size.height), im: SIMD4(1, 0, 0, 1),
                         io: SIMD4(repeating: 0), uv: SIMD4(0, 0, 1, 1))
        var p = pass
        encoder.setRenderPipelineState(kit.state(pipe))
        encoder.setVertexBytes(&q, length: MemoryLayout<QuadData>.stride, index: 0)
        encoder.setFragmentBytes(&p, length: MemoryLayout<PassData>.stride, index: 0)
        for (i, t) in textures.enumerated() where t != nil { encoder.setFragmentTexture(t, index: i) }
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
    }

    func fill(_ colour: InkColour, _ alpha: Double = 1) {
        var s = ShapeData()
        s.colour = colour.premultiplied(alpha)
        let r = CGRect(x: -view.dx, y: -view.dy, width: size.width / view.scale, height: size.height / view.scale)
        quad(.solid, r, shape: s, soft: false)
    }
}

extension CGAffineTransform {
    var across: CGFloat { hypot(a, b) }
    var down: CGFloat { hypot(c, d) }
    /// the smallest upright box around a rectangle after the turn
    func box(_ r: CGRect) -> CGRect { r.applying(self) }
}

extension ShapeData {
    enum Edge {
        case none, box(CGRect), round(CGRect, Double), circle(CGRect, Double), cut(CGRect)
    }

    init(_ edge: Edge, reveal: CGRect? = nil, alpha: Double = 1, colour: InkColour? = nil) {
        self.init()
        if let reveal { self.reveal = SIMD4(CGRect(x: reveal.minX, y: reveal.minY, width: max(0, reveal.width), height: max(0, reveal.height))) }
        switch edge {
        case .none: break
        case .box(let r): (box, px.z) = (SIMD4(r), 1)
        case .round(let r, let radius): (box, px.z, px.w) = (SIMD4(r), 2, Float(min(radius, r.width / 2, r.height / 2)))
        case .circle(let r, let radius): (box, px.z, px.w) = (SIMD4(r), 3, Float(radius))
        case .cut(let r): (box, px.z) = (SIMD4(r), 4)
        }
        opt.x = Float(alpha)
        if let colour { self.colour = colour.premultiplied() }
    }
}
