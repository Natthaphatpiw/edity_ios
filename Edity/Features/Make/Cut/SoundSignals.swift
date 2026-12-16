import AVFoundation
import Accelerate

/// What the phone hears in a clip before any AI does: the exact silences, the level, the waveform (MOBILE_API.md 6.1).
/// The numbers must come out as on the web: the same clip gets the same cut there.
struct SoundSignals: Codable, Hashable, Sendable {
    struct Span: Codable, Hashable, Sendable { var start: Double; var end: Double }
    enum Issue: String, Codable, Sendable { case noAudio = "no-audio", tooQuiet = "too-quiet" }
    var silences: [Span] = []
    var peaks: [Float] = []
    var peaksPerSecond = 50.0
    var loudnessDb = 0.0
    var noiseFloorDb = 0.0
    var peakDb = 0.0
    var audioIssue: Issue?

    func silences(from: Double, to: Double) -> [Span] { silences.filter { $0.end > from && $0.start < to } }

    static let rate = 16_000

    /// nil when the file holds no sound that can be read
    static func of(_ file: URL) async -> SoundSignals? { await samples(file).flatMap { $0.isEmpty ? nil : measure($0) } }

    static func measure(_ data: [Float], minSilence: Double = 0.25, windowMs: Double = 20) -> SoundSignals {
        let sr = Double(rate), win = max(1, Int((sr * windowMs / 1000).rounded())), n = data.count / win
        let peakWin = max(1, Int((sr / 50).rounded()))
        var out = SoundSignals(), loudest: Float = 0
        var db = [Double](repeating: 0, count: n)
        data.withUnsafeBufferPointer { p in
            guard let base = p.baseAddress else { return }
            for i in stride(from: 0, to: data.count, by: peakWin) {
                var m: Float = 0
                vDSP_maxmgv(base + i, 1, &m, vDSP_Length(min(peakWin, data.count - i)))
                loudest = max(loudest, m)
                out.peaks.append(min(1, m))
            }
            for w in 0..<n {
                var rms: Float = 0
                vDSP_rmsqv(base + w * win, 1, &rms, vDSP_Length(win))
                db[w] = 20 * log10(Double(rms) + 1e-9)
            }
        }
        let peakDb = 20 * log10(Double(loudest) + 1e-9)
        let sorted = db.sorted()
        func at(_ share: Double, _ fallback: Double) -> Double { let i = Int(Double(sorted.count) * share); return sorted.indices.contains(i) ? sorted[i] : fallback }
        let floor = at(0.15, -60), speech = at(0.7, -20)
        out.audioIssue = peakDb < -55 ? .noAudio : peakDb < -26 || speech < -36 ? .tooQuiet : nil
        let threshold = max(-52, min(-28, min(floor + 10, speech - 14)))
        if out.audioIssue == nil {
            func round3(_ x: Double) -> Double { (x * 1000).rounded() / 1000 }
            var from: Int?
            for w in 0...n {
                let silent = w < n && db[w] < threshold
                if silent { from = from ?? w } else if let f = from {
                    let s = Double(f * win) / sr, e = Double(w * win) / sr
                    if e - s >= minSilence { out.silences.append(Span(start: round3(s), end: round3(e))) }
                    from = nil
                }
            }
        }
        let voiced = sorted.filter { $0 >= threshold }
        out.loudnessDb = voiced.indices.contains(voiced.count / 2) ? voiced[voiced.count / 2] : speech
        out.noiseFloorDb = floor
        out.peakDb = (peakDb * 10).rounded() / 10
        return out
    }

    /// the clip's sound as one channel of 16 kHz samples, silence where the sound track starts later than the picture
    private static func samples(_ file: URL) async -> [Float]? {
        let asset = AVURLAsset(url: file)
        guard let track = try? await asset.loadTracks(withMediaType: .audio).first, let reader = try? AVAssetReader(asset: asset) else { return nil }
        let out = AVAssetReaderTrackOutput(track: track, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
        out.alwaysCopiesSampleData = false
        guard reader.canAdd(out) else { return nil }
        reader.add(out)
        guard reader.startReading() else { return nil }
        var all: [Float] = []
        while let buffer = out.copyNextSampleBuffer() {
            if Task.isCancelled { reader.cancelReading(); return nil }
            guard let block = CMSampleBufferGetDataBuffer(buffer) else { continue }
            if all.isEmpty { let first = CMSampleBufferGetPresentationTimeStamp(buffer).seconds; if first.isFinite, first > 0 { all = .init(repeating: 0, count: Int(first * Double(rate))) } }
            let bytes = CMBlockBufferGetDataLength(block), count = bytes / MemoryLayout<Float>.size, old = all.count
            all.append(contentsOf: repeatElement(0, count: count))
            all.withUnsafeMutableBytes { p in _ = CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count * MemoryLayout<Float>.size, destination: p.baseAddress!.advanced(by: old * MemoryLayout<Float>.size)) }
        }
        return reader.status == .completed ? all : nil
    }
}
