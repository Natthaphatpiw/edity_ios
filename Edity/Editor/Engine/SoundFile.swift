import AVFoundation
import Accelerate
import CryptoKit
import os

/// The sound of one file as 48 kHz stereo, kept on disk and read from there, so an hour of footage does not sit in memory.
final class SoundFile: @unchecked Sendable {
    static let rate = 48_000.0
    private let data: Data
    let frames: Int
    /// the loudest of each 1/50 s, 0...1
    let peaks: [Float]
    var seconds: Double { Double(frames) / Self.rate }

    private init(_ data: Data) {
        self.data = data
        let frames = data.count / 4
        self.frames = frames
        let step = Int(Self.rate / 50)
        var peaks = [Float](repeating: 0, count: (frames + step - 1) / step)
        data.withUnsafeBytes { raw in
            let s = raw.bindMemory(to: Int16.self)
            var room = [Float](repeating: 0, count: step * 2)
            for i in peaks.indices {
                let n = min(step, frames - i * step) * 2
                guard n > 0 else { break }
                vDSP_vflt16(s.baseAddress! + i * step * 2, 1, &room, 1, vDSP_Length(n))
                var top: Float = 0
                vDSP_maxmgv(room, 1, &top, vDSP_Length(n))
                peaks[i] = top / 32768
            }
        }
        self.peaks = peaks
    }

    func read<T>(_ body: (UnsafePointer<Int16>) -> T) -> T { data.withUnsafeBytes { body($0.bindMemory(to: Int16.self).baseAddress!) } }

    // MARK: opening

    private static let folder: URL = {
        let u = URL.cachesDirectory.appending(path: "sound")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }()
    private static let open = OSAllocatedUnfairLock(initialState: [String: Task<SoundFile?, Never>]())

    /// nil when the file has no sound that can be read
    static func of(_ url: URL, id: String) async -> SoundFile? {
        // Identical asset ids in different accounts must not reuse decoded samples.
        let digest = SHA256.hash(data: Data(url.path.utf8)).map { String(format: "%02x", $0) }.joined()
        let key = digest + ":" + id
        let task = open.withLock { all in
            if let t = all[key] { return t }
            let t = Task.detached(priority: .userInitiated) { await decode(url, digest) }
            all[key] = t
            return t
        }
        let got = await task.value
        if got == nil { open.withLock { $0[key] = nil } }
        return got
    }

    static func forget(_ ids: Set<String>) { open.withLock { all in all = all.filter { !ids.contains(String($0.key.dropFirst(65))) } } }

    private static func decode(_ url: URL, _ id: String) async -> SoundFile? {
        let to = folder.appending(path: "\(id).pcm")
        if let d = try? Data(contentsOf: to, options: .alwaysMapped), d.count > 4 { return SoundFile(d) }
        let asset = AVURLAsset(url: url, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        guard let track = try? await asset.loadTracks(withMediaType: .audio).first, let reader = try? AVAssetReader(asset: asset) else { return nil }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 2, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
        ])
        output.alwaysCopiesSampleData = false
        guard reader.canAdd(output) else { return nil }
        reader.add(output)
        guard reader.startReading() else { return nil }
        let part = folder.appending(path: "\(id)-\(UUID().uuidString.prefix(6)).part")
        FileManager.default.createFile(atPath: part.path, contents: nil)
        guard let file = try? FileHandle(forWritingTo: part) else { return nil }
        defer { try? FileManager.default.removeItem(at: part) }
        var first = true
        while let sample = output.copyNextSampleBuffer() {
            guard let block = CMSampleBufferGetDataBuffer(sample) else { continue }
            if first {
                // sound that starts after the picture keeps its place
                let late = CMSampleBufferGetPresentationTimeStamp(sample).seconds
                if late > 0.0005, late < 3600 { try? file.write(contentsOf: Data(count: Int(late * rate) * 4)) }
                first = false
            }
            var length = 0, at: UnsafeMutablePointer<CChar>?
            guard CMBlockBufferGetDataPointer(block, atOffset: 0, lengthAtOffsetOut: nil, totalLengthOut: &length, dataPointerOut: &at) == noErr, let at else { continue }
            guard (try? file.write(contentsOf: Data(bytesNoCopy: at, count: length, deallocator: .none))) != nil else { return nil }
        }
        try? file.close()
        guard reader.status == .completed else { return nil }
        try? FileManager.default.removeItem(at: to)
        guard (try? FileManager.default.moveItem(at: part, to: to)) != nil, let d = try? Data(contentsOf: to, options: .alwaysMapped), d.count > 4 else { return nil }
        return SoundFile(d)
    }
}

/// What can be said about a file's sound: where nobody speaks, and whether it is loud enough to use.
struct SoundCheck: Sendable, Equatable {
    enum Level { case fine, low, none }
    var silences: [ClosedRange<Double>] = []
    var level = Level.fine

    init(_ s: SoundFile) {
        let size = Int(SoundFile.rate / 50)
        let n = s.frames / size
        guard n > 0 else { level = .none; return }
        var levels = [Float](repeating: -120, count: n)
        s.read { p in
            var room = [Float](repeating: 0, count: size * 2)
            for i in 0..<n {
                vDSP_vflt16(p + i * size * 2, 1, &room, 1, vDSP_Length(size * 2))
                var rms: Float = 0
                vDSP_rmsqv(room, 1, &rms, vDSP_Length(size * 2))
                levels[i] = 20 * log10(max(1e-6, rms / 32768))
            }
        }
        let sorted = levels.sorted()
        func share(_ q: Double) -> Float { sorted[min(n - 1, Int(Double(n) * q))] }
        let floor = share(0.15), speech = share(0.7)
        let line = min(max(min(floor + 10, speech - 14), -52), -28)
        var from: Int?
        for i in 0...n {
            let quiet = i < n && levels[i] < line
            if quiet { from = from ?? i } else if let a = from {
                if Double(i - a) * 0.02 >= 0.25 { silences.append(Double(a) * 0.02...Double(i) * 0.02) }
                from = nil
            }
        }
        let peak = 20 * log10(max(1e-6, s.peaks.max() ?? 0))
        level = peak < -55 ? .none : peak < -26 || speech < -36 ? .low : .fine
    }
}
