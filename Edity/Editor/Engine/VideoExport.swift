import AVFoundation
import CoreGraphics
import Foundation
import Metal

/// Renders a project to a file or to a still picture, with the same drawing as the player. Works without the editor on screen.
///
///     let file = try await VideoExport.run(project: p) { done in … }
///     let cover = await VideoExport.cover(of: p)
enum VideoExport {
    enum Quality: String, Sendable, CaseIterable { case high, small }

    /// bits a second for the picture. The website asks its encoder for a quality, not a size; phone footage at that quality needs about 1.6 times
    /// the figure the website falls back to.
    static func pictureRate(_ size: CGSize, fps: Int, _ q: Quality) -> Double {
        let base = 3_000_000 * pow(size.width * size.height / 2_073_600, 0.95) * (q == .high ? 2.0368 * 1.6 : 1.0757)
        return base * (fps > 30 ? 1.5 : 1)
    }

    /// the system stopped reading, writing or drawing because the app left the screen
    private static let interrupted = [-11847, Int(MTLCommandBufferError.notPermitted.rawValue)]

    static func soundRate(_ q: Quality) -> Double { q == .high ? 192_000 : 128_000 }

    /// about how many bytes the file will have
    static func bytes(_ p: Project, size: CGSize, fps: Int, _ q: Quality) -> Double {
        let sound = SoundMix.sounding(p).isEmpty ? 0 : soundRate(q)
        return (pictureRate(size, fps: fps, q) + sound) * p.length / 8
    }

    /// The phone cannot hold the file. While it is closed the writer keeps a second copy of it; a phone that does not say what is free is believed.
    static func isTooBig(_ bytes: Double, free: Int64?) -> Bool { free.map { $0 > 0 && Double($0) < bytes * 2 + 30_000_000 } ?? false }

    /// what the system would clear for something the person asked for
    static func freeSpace(at folder: URL = FileManager.default.temporaryDirectory) -> Int64? {
        let v = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        if let n = v?.volumeAvailableCapacityForImportantUsage, n > 0 { return n }
        return v?.volumeAvailableCapacity.map(Int64.init)
    }

    private static let full = "พื้นที่ในเครื่องไม่พอสำหรับไฟล์นี้ ลบไฟล์ที่ไม่ใช้แล้วลองใหม่ หรือเลือก 720p"

    /// `size` nil means 1080p for the project's shape. `progress` runs from 0 to 1 on the main actor. Cancel the task to stop; no file is left then.
    static func run(project: Project, size: CGSize? = nil, fps: Int = 30, quality: Quality = .high, limit: Double? = nil, watermark: String? = nil,
                    progress: (@MainActor @Sendable (Double) -> Void)? = nil) async throws -> URL {
        let wanted = size ?? project.aspectRatio.frame
        let size = CGSize(width: max(16, (wanted.width / 2).rounded() * 2), height: max(16, (wanted.height / 2).rounded() * 2))
        let length = min(project.length, limit ?? .infinity)
        guard length > 0.01 else { throw APIError(status: 0, message: "ไทม์ไลน์ว่าง ยังไม่มีอะไรให้ส่งออก") }
        guard let kit = RenderKit.shared, let renderer = FrameRenderer(kit) else { throw APIError(status: 0, message: "เครื่องนี้ส่งออกวิดีโอไม่ได้") }
        // said before minutes of work, not after them
        if isTooBig(bytes(project, size: size, fps: fps, quality), free: freeSpace()) { throw APIError(status: 0, message: full) }
        for a in project.assets { _ = await AssetFiles.fetch(a) }

        var sounds: [String: SoundFile] = [:]
        for id in Set(SoundMix.sounding(project).compactMap(\.assetId)) {
            try Task.checkCancellation()
            if let a = project.asset(id), let url = AssetFiles.url(a) { sounds[id] = await SoundFile.of(url, id: id) }
        }
        let mix = SoundMix(project) { sounds[$0] }
        let feed = await ExportFeed.open(project, kit, size: size)
        try feed.validateVideoSources(in: project, until: length)

        let to = FileManager.default.temporaryDirectory.appending(path: "edity-\(UUID().uuidString.prefix(8)).mp4")
        let job = try ExportJob(to, size: size, fps: fps, quality: quality, sound: mix.isSilent ? nil : mix, length: length, kit: kit)
        do {
            return try await withTaskCancellationHandler {
                try await Task.detached(priority: .userInitiated) {
                    try await job.run(project, renderer, feed, watermark: watermark, progress: progress)
                    return to
                }.value
            } onCancel: { job.stop() }
        } catch {
            job.cancel()
            try? FileManager.default.removeItem(at: to)
            if error is CancellationError { throw error }
            if let e = error as? APIError { throw e }
            if (error as NSError).code == AVError.Code.diskFull.rawValue { throw APIError(status: 0, message: full) }
            throw APIError(status: 0, message: interrupted.contains((error as NSError).code) ? "การส่งออกหยุดลงเพราะออกจากแอป เปิดแอปค้างไว้แล้วลองอีกครั้ง" : "สร้างไฟล์วิดีโอไม่สำเร็จ ลองอีกครั้ง หรือเลือก 720p")
        }
    }

    /// One frame as JPEG: at `time`, or a moment near the start. `side` is the longest edge in pixels.
    static func cover(of project: Project, at time: Double? = nil, side: CGFloat = 720) async -> Data? {
        let full = project.aspectRatio.frame, f = side / max(full.width, full.height)
        return await still(of: project, at: time ?? min(1, project.length / 4), size: CGSize(width: (full.width * f).rounded(), height: (full.height * f).rounded())).flatMap { SlotCard.jpeg($0, quality: 0.82) }
    }

    /// one clip at `time` with each of `looks`, for choosing between them
    static func samples(of clip: Clip, in project: Project, at time: Double, looks: [FilterSettings], size: CGSize) async -> [CGImage] {
        guard let kit = RenderKit.shared, let renderer = FrameRenderer(kit) else { return [] }
        var c = clip
        (c.transition, c.animationIn, c.animationOut, c.motion, c.keys, c.frame, c.fit, c.transform) = (nil, nil, nil, nil, nil, nil, "cover", .normal)
        var p = project
        p.clips = [c]
        let t = time.clamped(c.start...max(c.start, c.end - 0.04))
        let feed = await ExportFeed.open(p, kit, size: size, at: t)
        return await Task.detached { [p] in
            looks.compactMap { look in
                var q = p
                q.clips[0].filter = look
                guard !Task.isCancelled, let buffer = kit.queue.makeCommandBuffer(), let canvas = renderer.draw(q, at: t, size: size, from: feed, into: buffer) else { return nil }
                return kit.image(canvas, buffer)
            }
        }.value
    }

    /// the finished frame at `time`
    static func still(of project: Project, at time: Double, size: CGSize) async -> CGImage? {
        guard let kit = RenderKit.shared, let renderer = FrameRenderer(kit), project.length > 0 else { return nil }
        let t = min(max(0, time), max(0, project.length - 0.02))
        // only what is on screen then, so a long project does not open every file
        var p = project
        let cuts = Cuts(project)
        p.clips = project.clips.filter { $0.start <= t && t < cuts.shownUntil($0) }
        let feed = await ExportFeed.open(p, kit, size: size, at: t)
        return await Task.detached {
            guard let buffer = kit.queue.makeCommandBuffer(), let canvas = renderer.draw(p, at: t, size: size, from: feed, into: buffer) else { return nil as CGImage? }
            return kit.image(canvas, buffer)
        }.value
    }
}

/// One file being written.
private final class ExportJob: @unchecked Sendable {
    private let writer: AVAssetWriter
    private let video: AVAssetWriterInput
    private let pixels: AVAssetWriterInputPixelBufferAdaptor
    private let audio: AVAssetWriterInput?
    private let mix: SoundMix?
    private let limiter = SoundLimiter()
    private let format: CMAudioFormatDescription?
    private let size: CGSize, fps: Int, length: Double
    private let kit: RenderKit
    private let textures: FrameTextures
    private var heard = 0
    /// all the sound is written, or there is none
    private var silent = true
    private let stopped = NSLock()
    private var isStopped = false

    init(_ url: URL, size: CGSize, fps: Int, quality: VideoExport.Quality, sound: SoundMix?, length: Double, kit: RenderKit) throws {
        (self.size, self.fps, self.length, self.kit, mix) = (size, fps, length, kit, sound)
        textures = FrameTextures(kit)
        writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        writer.shouldOptimizeForNetworkUse = true
        video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: size.width, AVVideoHeightKey: size.height,
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: VideoExport.pictureRate(size, fps: fps, quality), AVVideoMaxKeyFrameIntervalDurationKey: 2, AVVideoExpectedSourceFrameRateKey: fps,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoH264EntropyModeKey: AVVideoH264EntropyModeCABAC,
            ] as [String: Any],
        ])
        video.expectsMediaDataInRealTime = false
        pixels = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: size.width, kCVPixelBufferHeightKey as String: size.height,
            kCVPixelBufferMetalCompatibilityKey as String: true, kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
        ])
        writer.add(video)
        if sound != nil {
            let a = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: SoundFile.rate, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: VideoExport.soundRate(quality)])
            a.expectsMediaDataInRealTime = false
            writer.add(a)
            audio = a
            silent = false
            var d = AudioStreamBasicDescription(mSampleRate: SoundFile.rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: 8, mFramesPerPacket: 1,
                                                mBytesPerFrame: 8, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
            var f: CMAudioFormatDescription?
            CMAudioFormatDescriptionCreate(allocator: nil, asbd: &d, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &f)
            format = f
        } else {
            audio = nil
            format = nil
        }
    }

    func stop() { stopped.withLock { isStopped = true } }
    func cancel() { if writer.status == .writing { writer.cancelWriting() } }
    private var isOver: Bool { stopped.withLock { isStopped } }

    private struct Drawn {
        var buffer: CVPixelBuffer
        var work: MTLCommandBuffer
        var frame: Int
    }

    func run(_ p: Project, _ renderer: FrameRenderer, _ feed: ExportFeed, watermark: String?, progress: (@MainActor @Sendable (Double) -> Void)?) async throws {
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        writer.startSession(atSourceTime: .zero)
        let count = max(1, Int((length * Double(fps) - 1e-6).rounded(.up)))
        var waiting: [Drawn] = []
        for i in 0..<count {
            if isOver { throw CancellationError() }
            let t = Double(i) / Double(fps)
            try autoreleasepool { waiting.append(try draw(p, renderer, feed, t, i, watermark)) }
            if waiting.count >= 3 { try await write(waiting.removeFirst()) }
            if i % fps == 0 { feed.close(before: t, p) }
            if i % 3 == 0, let progress { let done = Double(i) / Double(count); Task { @MainActor in progress(done * 0.98) } }
        }
        for d in waiting { try await write(d) }
        video.markAsFinished()
        while !silent {
            if isOver { throw CancellationError() }
            sound(to: length)
            if !silent { try await pause() }
        }
        writer.endSession(atSourceTime: CMTime(value: CMTimeValue(count), timescale: CMTimeScale(fps)))
        await writer.finishWriting()
        guard writer.status == .completed else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        if let progress { await progress(1) }
    }

    private func pause() async throws {
        if writer.status == .failed { throw writer.error ?? CocoaError(.fileWriteUnknown) }
        try await Task.sleep(for: .milliseconds(2))
    }

    private func draw(_ p: Project, _ renderer: FrameRenderer, _ feed: ExportFeed, _ t: Double, _ i: Int, _ mark: String?) throws -> Drawn {
        var made: CVPixelBuffer?
        guard let pool = pixels.pixelBufferPool, CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made) == kCVReturnSuccess, let made, let sheet = textures.source(made), let target = sheet.planes.first,
              let work = kit.queue.makeCommandBuffer(), let canvas = renderer.draw(p, at: t, size: size, from: feed, into: work, watermark: mark), let copy = work.makeBlitCommandEncoder() else { throw CocoaError(.fileWriteUnknown) }
        for (key, value) in [(kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2), (kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_ITU_R_709_2), (kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2)] {
            CVBufferSetAttachment(made, key, value, .shouldPropagate)
        }
        copy.copy(from: canvas, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(), sourceSize: MTLSize(width: canvas.width, height: canvas.height, depth: 1), to: target, destinationSlice: 0, destinationLevel: 0, destinationOrigin: MTLOrigin())
        copy.endEncoding()
        work.addCompletedHandler { _ in _ = sheet.hold.count }
        work.commit()
        renderer.done(canvas)
        return Drawn(buffer: made, work: work, frame: i)
    }

    private func write(_ d: Drawn) async throws {
        await d.work.completed()
        if let e = d.work.error { throw e }
        let t = Double(d.frame) / Double(fps)
        while !video.isReadyForMoreMediaData {
            if isOver { throw CancellationError() }
            sound(to: t + 1)
            try await pause()
        }
        sound(to: t + 1)
        guard pixels.append(d.buffer, withPresentationTime: CMTime(value: CMTimeValue(d.frame), timescale: CMTimeScale(fps))) else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }

    /// writes the sound up to `end`, as far as the file takes it now
    private func sound(to end: Double) {
        guard !silent, let audio, let mix, let format else { return }
        let all = Int(length * SoundFile.rate), last = min(all, Int(end * SoundFile.rate))
        while heard < last, audio.isReadyForMoreMediaData {
            let n = min(4800, last - heard)
            var block: CMBlockBuffer?
            guard CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: n * 8, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: n * 8, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == noErr,
                  let block else { return }
            var at: UnsafeMutablePointer<CChar>?
            CMBlockBufferGetDataPointer(block, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: nil, dataPointerOut: &at)
            at?.withMemoryRebound(to: Float.self, capacity: n * 2) { limiter.run(mix, into: $0, from: heard, count: n) }
            var sample: CMSampleBuffer?
            CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: block, formatDescription: format, sampleCount: n, presentationTimeStamp: CMTime(value: CMTimeValue(heard), timescale: 48_000), packetDescriptions: nil, sampleBufferOut: &sample)
            guard let sample, audio.append(sample) else { return }
            heard += n
        }
        // said at once: a writer that still expects sound stops taking pictures near the end
        if heard >= all {
            audio.markAsFinished()
            silent = true
        }
    }
}
