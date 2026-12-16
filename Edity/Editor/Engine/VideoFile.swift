import AVFoundation
import CoreGraphics

/// A video file opened for reading: what its picture track is like once, readers as many as needed.
final class VideoFile: @unchecked Sendable {
    let asset: AVURLAsset
    let track: AVAssetTrack
    let natural: CGSize
    let turn: CGAffineTransform
    let fps: Double
    let seconds: Double
    /// Many files begin with a moment of nothing before their first frame. It is read as black; browsers show the first frame there, and so does this app.
    let lead: Double

    private init(_ asset: AVURLAsset, _ track: AVAssetTrack, _ natural: CGSize, _ turn: CGAffineTransform, _ fps: Float, _ range: CMTimeRange, lead: Double) {
        (self.asset, self.track, self.natural, self.turn, self.lead) = (asset, track, natural, turn, lead)
        self.fps = fps > 0 ? Double(fps) : 30
        seconds = range.end.seconds
    }

    static func open(_ url: URL) async throws -> VideoFile {
        let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        guard let track = try await asset.loadTracks(withMediaType: .video).first else { throw CocoaError(.fileReadCorruptFile) }
        let (size, turn, fps, range, parts) = try await track.load(.naturalSize, .preferredTransform, .nominalFrameRate, .timeRange, .segments)
        let lead = parts.count > 1 && parts[0].isEmpty ? parts[0].timeMapping.target.end.seconds : 0
        return VideoFile(asset, track, size, turn, fps, range, lead: lead)
    }

    /// Frames from `time` on, no larger than needed: `side` is the longest edge in px, nil for the size in the file.
    func reader(from time: Double, side: Double?) -> FrameReader? { FrameReader(self, from: time, side: side) }
}

/// Reads a file forwards, frame by frame. HDR footage comes out as ordinary Rec. 709 video.
final class FrameReader {
    struct Frame {
        var buffer: CVPixelBuffer
        var time: Double
    }

    private let reader: AVAssetReader
    private let output: AVAssetReaderTrackOutput
    private let lead: Double

    fileprivate init?(_ file: VideoFile, from time: Double, side: Double?) {
        guard let reader = try? AVAssetReader(asset: file.asset) else { return nil }
        var settings: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
            kCVPixelBufferMetalCompatibilityKey as String: true,
            AVVideoColorPropertiesKey: [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2],
        ]
        let longest = max(file.natural.width, file.natural.height)
        if let side, side < longest * 0.9 {
            settings[kCVPixelBufferWidthKey as String] = max(16, Int(file.natural.width * side / longest / 2) * 2)
            settings[kCVPixelBufferHeightKey as String] = max(16, Int(file.natural.height * side / longest / 2) * 2)
        }
        output = AVAssetReaderTrackOutput(track: file.track, outputSettings: settings)
        output.alwaysCopiesSampleData = false
        lead = file.lead
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        reader.timeRange = CMTimeRange(start: CMTime(seconds: max(0, time), preferredTimescale: 90_000), duration: .positiveInfinity)
        guard reader.startReading() else { return nil }
        self.reader = reader
    }

    deinit { reader.cancelReading() }

    func next() -> Frame? {
        while let sample = output.copyNextSampleBuffer() {
            let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
            guard time > lead - 0.001, let buffer = CMSampleBufferGetImageBuffer(sample) else { continue }
            return Frame(buffer: buffer, time: time)
        }
        return nil
    }
}
