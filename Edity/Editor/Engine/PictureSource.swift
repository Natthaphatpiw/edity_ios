import CoreGraphics
import CoreVideo
import Metal
import simd

/// One picture ready to draw: a still, or the frame of a video that belongs to a moment.
struct PictureSource {
    /// one texture with colour and see-through, or brightness and colour apart
    var planes: [MTLTexture]
    /// px as shown: turned the right way up
    var size: CGSize
    /// where a point of the shown picture (0...1) lies in the texture (0...1)
    var turn = CGAffineTransform.identity
    var yuv: (SIMD4<Float>, SIMD4<Float>)?
    /// changes when the picture does
    var stamp = 0
    /// what must live until the frame is drawn
    var hold: [Any] = []

    var data: PictureData {
        var p = PictureData()
        p.uvm = SIMD4(turn.a, turn.b, turn.c, turn.d)
        p.uvo = SIMD4(turn.tx, turn.ty, 0, 0)
        if let yuv {
            (p.yuv, p.yuvm) = yuv
            p.flags.w = 1
        }
        return p
    }
}

/// Where the drawing gets its pictures. The player hands over what it has; the export waits for the exact frame.
protocol FrameSources: AnyObject {
    func video(_ clip: Clip, _ asset: MediaAsset, at source: Double) -> PictureSource?
    func image(_ asset: MediaAsset) -> PictureSource?
}

/// Video frames as textures, without a copy.
final class FrameTextures {
    private var cache: CVMetalTextureCache?

    init(_ kit: RenderKit) { CVMetalTextureCacheCreate(nil, nil, kit.device, nil, &cache) }

    /// `turn` is the track's own transform, `shown` the size after it
    func source(_ buffer: CVPixelBuffer, turn: CGAffineTransform = .identity, natural: CGSize? = nil) -> PictureSource? {
        guard let cache else { return nil }
        let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer)
        let whole = CGRect(origin: .zero, size: natural ?? CGSize(width: w, height: h))
        let shown = whole.applying(turn)
        var out = PictureSource(planes: [], size: CGSize(width: abs(shown.width), height: abs(shown.height)))
        if turn != .identity {
            let back = turn.inverted()
            func at(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
                let p = CGPoint(x: shown.minX + u * shown.width, y: shown.minY + v * shown.height).applying(back)
                return CGPoint(x: p.x / whole.width, y: p.y / whole.height)
            }
            let o = at(0, 0), x = at(1, 0), y = at(0, 1)
            out.turn = CGAffineTransform(a: x.x - o.x, b: x.y - o.y, c: y.x - o.x, d: y.y - o.y, tx: o.x, ty: o.y)
        }
        func plane(_ i: Int, _ format: MTLPixelFormat) -> Bool {
            let pw = CVPixelBufferIsPlanar(buffer) ? CVPixelBufferGetWidthOfPlane(buffer, i) : w, ph = CVPixelBufferIsPlanar(buffer) ? CVPixelBufferGetHeightOfPlane(buffer, i) : h
            var t: CVMetalTexture?
            guard CVMetalTextureCacheCreateTextureFromImage(nil, cache, buffer, nil, format, pw, ph, i, &t) == kCVReturnSuccess, let t, let m = CVMetalTextureGetTexture(t) else { return false }
            out.planes.append(m)
            out.hold.append(t)
            return true
        }
        let type = CVPixelBufferGetPixelFormatType(buffer)
        if type == kCVPixelFormatType_32BGRA { guard plane(0, .bgra8Unorm) else { return nil } } else {
            guard plane(0, .r8Unorm), plane(1, .rg8Unorm) else { return nil }
            out.yuv = Self.matrix(buffer, full: type == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)
        }
        out.hold.append(buffer)
        return out
    }

    private static func matrix(_ buffer: CVPixelBuffer, full: Bool) -> (SIMD4<Float>, SIMD4<Float>) {
        let name = CVBufferCopyAttachment(buffer, kCVImageBufferYCbCrMatrixKey, nil) as? String
        let (kr, kb): (Float, Float) = name == kCVImageBufferYCbCrMatrix_ITU_R_601_4 as String ? (0.299, 0.114) : name == kCVImageBufferYCbCrMatrix_ITU_R_2020 as String ? (0.2627, 0.0593) : (0.2126, 0.0722)
        let kg = 1 - kr - kb
        let range = full ? SIMD4<Float>(1, 0, 1, 0) : SIMD4<Float>(255 / 219, 16 / 255, 255 / 224, 0)
        return (range, SIMD4(2 * (1 - kr), -2 * kb * (1 - kb) / kg, -2 * kr * (1 - kr) / kg, 2 * (1 - kb)))
    }

    func flush() { if let cache { CVMetalTextureCacheFlush(cache, 0) } }
}
