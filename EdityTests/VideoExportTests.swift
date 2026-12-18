import AVFoundation
import Foundation
import Testing
@testable import Edity

private final class FixtureBundle {}

extension MediaFolder {
/// Input is one second of red/440 Hz followed by one second of blue/880 Hz.
/// Reverse the order of two trimmed halves. The cut must land on the exact frame.
struct VideoExportTests {
    @Test func missingVideoCannotBeExportedAsBlackFrames() async throws {
        var p = TimelineOps.create("Missing source")
        let missing = MediaAsset(id: TimelineOps.id("missing"), kind: .video, name: "missing", duration: 1, width: 180, height: 320, hasAudio: false)
        var clip = TimelineOps.videoClip(missing, at: 0)
        clip.trackId = p.main.id
        p.assets = [missing]
        p.clips = [clip]
        do {
            let url = try await VideoExport.run(project: p, size: CGSize(width: 180, height: 320))
            try? FileManager.default.removeItem(at: url)
            Issue.record("A missing video should have stopped export.")
        } catch let error as APIError {
            #expect(error.status == 400)
        }
    }

    @Test func trimmedVideoAndSound() async throws {
        let fixture = try #require(Bundle(for: FixtureBundle.self).url(forResource: "edity-cut-source", withExtension: "mp4"))
        let asset = MediaAsset(id: TimelineOps.id("test"), kind: .video, name: "fixture", duration: 2, width: 180, height: 320, hasAudio: true)
        let path = MediaFile.folder.appending(path: "\(asset.id).mp4")
        try FileManager.default.copyItem(at: fixture, to: path)
        defer { try? FileManager.default.removeItem(at: path) }
        var p = TimelineOps.create("Export test")
        p.assets = [asset]
        var blue = TimelineOps.videoClip(asset, at: 0, from: 1.25, to: 1.75)
        var red = TimelineOps.videoClip(asset, at: 0.5, from: 0.25, to: 0.75)
        blue.trackId = p.main.id
        red.trackId = p.main.id
        p.clips = [blue, red]
        for rate in [24, 30, 60] {
            p.fps = Double(rate)
            let file = try await VideoExport.run(project: p, size: CGSize(width: 180, height: 320), fps: rate)
            let output = FileManager.default.temporaryDirectory.appending(path: "edity-test-\(rate).mp4")
            try? FileManager.default.removeItem(at: output)
            try FileManager.default.moveItem(at: file, to: output)
            let movie = AVURLAsset(url: output)
            let duration = try await movie.load(.duration)
            #expect(abs(duration.seconds - 1) < 1 / Double(rate))
            let audio = try await movie.loadTracks(withMediaType: .audio)
            #expect(audio.count == 1)
            let images = AVAssetImageGenerator(asset: movie)
            images.requestedTimeToleranceBefore = .zero
            images.requestedTimeToleranceAfter = .zero
            for frame in [0, rate / 2 - 1, rate / 2, rate - 1] {
                let pts = CMTime(value: Int64(frame), timescale: Int32(rate))
                let (image, actual) = try await images.image(at: pts)
                #expect(abs(actual.seconds - pts.seconds) < 0.0001)
                let context = try #require(CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
                context.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
                let rgb = try #require(context.data).assumingMemoryBound(to: UInt8.self)
                let difference = Int(rgb[0]) - Int(rgb[2])
                #expect(frame < rate / 2 ? difference < -100 : difference > 100, "fps=\(rate) frame=\(frame)")
            }
        }
    }
}
}
