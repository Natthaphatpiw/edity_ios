import AVFoundation
import os

/// Plays the mix and is the clock of the player: the picture follows what is heard. Runs on the same clock when the project is silent.
final class SoundPlayer: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: SoundFile.rate, channels: 2)!
    private let queue = DispatchQueue(label: "edity.sound", qos: .userInteractive)
    private let limiter = SoundLimiter()
    private static let chunk = 4800

    private let lock = NSLock()
    private var mix: SoundMix?
    private var first = 0
    private var next = 0
    private var run = 0
    private var began: CFTimeInterval = 0
    private var hears = false
    private var last = 0.0
    private var hush = false

    /// the clock runs and nothing is heard: the picture plays while somebody records a voice over it
    var quiet: Bool {
        get { lock.withLock { hush } }
        set { lock.withLock { hush = newValue } }
    }

    init() {
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
    }

    /// what is heard from the next tenth of a second on
    func use(_ mix: SoundMix) { lock.withLock { self.mix = mix } }

    func play(from time: Double) {
        queue.sync {
            node.stop()
            let id = lock.withLock {
                run += 1
                first = Int((max(0, time) * SoundFile.rate).rounded())
                next = first
                began = CACurrentMediaTime()
                last = max(0, time)
                return run
            }
            limiter.reset()
            #if os(iOS)
            // a recording owns the session while it runs; playing must not take the microphone away
            if !quiet {
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playback, mode: .moviePlayback)
                try? session.setActive(true)
            }
            #endif
            if !engine.isRunning { try? engine.start() }
            hears = engine.isRunning
            guard hears else { return }
            for _ in 0..<3 { schedule(id) }
            node.play()
        }
    }

    func stop() {
        queue.sync {
            lock.withLock { run += 1 }
            node.stop()
            engine.pause()
        }
    }

    /// the moment of the timeline that is heard now
    var now: Double {
        let (first, began, hears) = lock.withLock { (self.first, self.began, self.hears) }
        let start = Double(first) / SoundFile.rate
        var t = start + CACurrentMediaTime() - began
        if hears {
            guard let at = node.lastRenderTime, let played = node.playerTime(forNodeTime: at) else { return lock.withLock { last } }
            t = start + Double(played.sampleTime) / played.sampleRate - Self.latency
        }
        return lock.withLock {
            last = max(last, t)
            return last
        }
    }

    /// Bluetooth headphones speak up to a fifth of a second late
    private static var latency: Double {
        #if os(iOS)
        AVAudioSession.sharedInstance().outputLatency
        #else
        0
        #endif
    }

    private func schedule(_ id: Int) {
        let (mix, at, live) = lock.withLock { (hush ? nil : self.mix, next, run == id) }
        guard live, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(Self.chunk)), let out = buffer.floatChannelData else { return }
        buffer.frameLength = AVAudioFrameCount(Self.chunk)
        var pairs = [Float](repeating: 0, count: Self.chunk * 2)
        if let mix { limiter.run(mix, into: &pairs, from: at, count: Self.chunk) }
        for i in 0..<Self.chunk {
            out[0][i] = pairs[i * 2]
            out[1][i] = pairs[i * 2 + 1]
        }
        lock.withLock { next += Self.chunk }
        node.scheduleBuffer(buffer, completionCallbackType: .dataConsumed) { [weak self] _ in self?.queue.async { self?.schedule(id) } }
    }
}
