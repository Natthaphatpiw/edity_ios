import CoreGraphics
import Foundation
import Metal
import simd

/// The graphics processor and the compiled passes, shared by every renderer. nil only where there is no Metal at all.
final class RenderKit: @unchecked Sendable {
    static let shared = RenderKit()

    let device: MTLDevice
    let queue: MTLCommandQueue
    private let pipes: [Pipe: MTLRenderPipelineState]

    enum Pipe: String, CaseIterable {
        case solid, layer, picture, edge
        case copy, blur, blend, grey

        /// laid over what is there, or written in its place
        var isOver: Bool { self == .solid || self == .layer || self == .picture || self == .edge }
    }

    private init?() {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        let options = MTLCompileOptions()
        options.mathMode = .fast
        guard let library = try? device.makeLibrary(source: RenderShaders.source, options: options) else { return nil }
        var pipes: [Pipe: MTLRenderPipelineState] = [:]
        for pipe in Pipe.allCases {
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = library.makeFunction(name: "quadVertex")
            d.fragmentFunction = library.makeFunction(name: pipe.rawValue + "Fragment")
            let c = d.colorAttachments[0]!
            c.pixelFormat = .bgra8Unorm
            c.isBlendingEnabled = pipe.isOver
            c.sourceRGBBlendFactor = .one
            c.sourceAlphaBlendFactor = .one
            c.destinationRGBBlendFactor = .oneMinusSourceAlpha
            c.destinationAlphaBlendFactor = .oneMinusSourceAlpha
            guard let state = try? device.makeRenderPipelineState(descriptor: d) else { return nil }
            pipes[pipe] = state
        }
        (self.device, self.queue, self.pipes) = (device, queue, pipes)
    }

    func state(_ p: Pipe) -> MTLRenderPipelineState { pipes[p]! }

    func target(_ w: Int, _ h: Int) -> MTLTexture? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: max(1, w), height: max(1, h), mipmapped: false)
        d.usage = [.renderTarget, .shaderRead]
        d.storageMode = .private
        return device.makeTexture(descriptor: d)
    }

    /// Pixels drawn by Core Graphics, as a picture the passes can read. `levels` keeps a big picture smooth when it is shown small.
    func texture(_ image: Bitmap, levels: Bool = false) -> MTLTexture? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: image.isMask ? .r8Unorm : .bgra8Unorm, width: image.width, height: image.height, mipmapped: levels)
        d.usage = .shaderRead
        guard let t = device.makeTexture(descriptor: d) else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, image.width, image.height), mipmapLevel: 0, withBytes: image.data, bytesPerRow: image.rowBytes)
        if levels, t.mipmapLevelCount > 1, let b = queue.makeCommandBuffer(), let e = b.makeBlitCommandEncoder() {
            e.generateMipmaps(for: t)
            e.endEncoding()
            b.commit()
        }
        return t
    }

    func table(_ bytes: [UInt8]) -> MTLTexture? {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: bytes.count, height: 1, mipmapped: false)
        d.usage = .shaderRead
        guard let t = device.makeTexture(descriptor: d) else { return nil }
        t.replace(region: MTLRegionMake2D(0, 0, bytes.count, 1), mipmapLevel: 0, withBytes: bytes, bytesPerRow: bytes.count)
        return t
    }
}

/// A picture in memory that Core Graphics draws into: y goes down, colours stay encoded.
final class Bitmap {
    let width: Int, height: Int, isMask: Bool
    let context: CGContext
    var rowBytes: Int { context.bytesPerRow }
    var data: UnsafeMutableRawPointer { context.data! }

    init?(width: Int, height: Int, mask: Bool = false) {
        guard width > 0, height > 0, width <= 8192, height <= 8192 else { return nil }
        let made = mask
            ? CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
            : CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: InkColour.space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        guard let made else { return nil }
        (self.width, self.height, isMask, context) = (width, height, mask, made)
        made.translateBy(x: 0, y: CGFloat(height))
        made.scaleBy(x: 1, y: -1)
    }
}

/// Spare textures for passes within a frame, used again by the next one.
final class TexturePool {
    private let kit: RenderKit
    private var free: [Int: [MTLTexture]] = [:]
    private var lent: [MTLTexture] = []

    init(_ kit: RenderKit) { self.kit = kit }

    private func key(_ w: Int, _ h: Int) -> Int { w << 16 | h }

    func take(_ w: Int, _ h: Int) -> MTLTexture? {
        if let t = free[key(w, h)]?.popLast() { return t }
        return kit.target(w, h)
    }

    /// free for the next pass of this frame already: passes run in the order they were written
    func give(_ t: MTLTexture?) {
        guard let t else { return }
        free[key(t.width, t.height), default: []].append(t)
    }

    func trim() { if free.values.reduce(0, { $0 + $1.count }) > 24 { free.removeAll() } }
    func empty() { free.removeAll() }
}

/// Keeps what was used last, up to a size.
final class Keep<Value> {
    private var items: [Int: (value: Value, bytes: Int, used: Int, frame: Int)] = [:]
    private var total = 0, clock = 0, frame = 0
    private let limit: Int

    init(bytes: Int) { limit = bytes }

    /// A new frame begins. What this one and the one before it showed stays whatever it weighs, or it would be read anew for every frame.
    func next() { frame += 1 }

    subscript(key: Int) -> Value? {
        guard let hit = items[key] else { return nil }
        clock += 1
        items[key]!.used = clock
        items[key]!.frame = frame
        return hit.value
    }

    func set(_ key: Int, _ value: Value, bytes: Int) {
        clock += 1
        if let old = items[key] { total -= old.bytes }
        items[key] = (value, bytes, clock, frame)
        total += bytes
        guard total > limit, items.count > 1 else { return }
        for (k, v) in items.sorted(by: { $0.value.used < $1.value.used }) where total > limit * 3 / 4 && k != key && v.frame < frame - 1 {
            total -= v.bytes
            items[k] = nil
        }
    }

    func remove(_ key: Int) { if let old = items.removeValue(forKey: key) { total -= old.bytes } }
    func empty() { items.removeAll(); total = 0 }
}

struct QuadData {
    var rect: SIMD4<Float>, m: SIMD4<Float>, o: SIMD4<Float>, v: SIMD4<Float>, im: SIMD4<Float>, io: SIMD4<Float>, uv: SIMD4<Float>
}

struct ShapeData {
    var reveal = SIMD4<Float>(0, 0, -1, -1), box = SIMD4<Float>(repeating: 0), px = SIMD4<Float>(1, 1, 0, 0), colour = SIMD4<Float>(repeating: 0), opt = SIMD4<Float>(1, 1, 0, 0)
}

struct PictureData {
    var uvm = SIMD4<Float>(1, 0, 0, 1), uvo = SIMD4<Float>(repeating: 0), crop = SIMD4<Float>(0, 0, 1, 1), size = SIMD4<Float>(1, 1, 0, 0)
    var basic = SIMD4<Float>(1, 1, 1, 0), tone = SIMD4<Float>(repeating: 0), detail = SIMD4<Float>(repeating: 0), flags = SIMD4<Float>(repeating: 0)
    var key = SIMD4<Float>(repeating: 0), keyOpt = SIMD4<Float>(repeating: 0), mask = SIMD4<Float>(repeating: 0), maskOpt = SIMD4<Float>(repeating: 0)
    var yuv = SIMD4<Float>(1, 0, 1, 0), yuvm = SIMD4<Float>(repeating: 0)
    var hsl = (SIMD4<Float>(repeating: 0), SIMD4<Float>(repeating: 0), SIMD4<Float>(repeating: 0), SIMD4<Float>(repeating: 0), SIMD4<Float>(repeating: 0), SIMD4<Float>(repeating: 0))
}

struct PassData { var a = SIMD4<Float>(repeating: 0), b = SIMD4<Float>(repeating: 0) }

extension SIMD4<Float> {
    @_disfavoredOverload init(_ x: Double, _ y: Double, _ z: Double, _ w: Double) { self.init(Float(x), Float(y), Float(z), Float(w)) }
    init(_ r: CGRect) { self.init(Float(r.minX), Float(r.minY), Float(r.width), Float(r.height)) }
}

extension RenderKit {
    /// Finishes `buffer` and reads the canvas back as a picture.
    func image(_ canvas: MTLTexture, _ buffer: MTLCommandBuffer) -> CGImage? {
        let w = canvas.width, h = canvas.height
        guard let out = device.makeBuffer(length: w * h * 4, options: .storageModeShared), let copy = buffer.makeBlitCommandEncoder(), let b = Bitmap(width: w, height: h) else { return nil }
        copy.copy(from: canvas, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(), sourceSize: MTLSize(width: w, height: h, depth: 1), to: out, destinationOffset: 0, destinationBytesPerRow: w * 4, destinationBytesPerImage: w * h * 4)
        copy.endEncoding()
        buffer.commit()
        buffer.waitUntilCompleted()
        guard buffer.error == nil else { return nil }
        memcpy(b.data, out.contents(), w * h * 4)
        return b.context.makeImage()
    }
}
