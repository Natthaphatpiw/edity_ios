import CoreVideo
import Foundation

/// The frames of one clip around the playhead. Decoding runs on its own queue a little ahead; a few frames behind are kept so stepping back is instant.
final class ClipStream: @unchecked Sendable {
    let file: VideoFile
    /// longest side in px the frames are read at
    let side: Double
    var used = 0

    private let queue = DispatchQueue(label: "edity.clip", qos: .userInitiated)
    private let lock = NSLock()
    private var frames: [FrameReader.Frame] = []
    private var reader: FrameReader?
    /// read from here on: the first frame kept is the one shown from this moment, even when the file begins later
    private var began = 0.0
    private var ended = false
    private var wanted = 0.0
    private var playing = false
    private var busy = false
    private var closed = false
    private let arrived: @Sendable () -> Void

    init(_ file: VideoFile, side: Double, arrived: @escaping @Sendable () -> Void) { (self.file, self.side, self.arrived) = (file, side, arrived) }

    func aim(_ time: Double, playing: Bool) {
        lock.lock()
        wanted = max(0, min(time, file.seconds))
        self.playing = playing
        let start = !busy && !closed
        if start { busy = true }
        lock.unlock()
        if start { queue.async { [weak self] in self?.work() } }
    }

    func close() {
        lock.withLock {
            closed = true
            frames = []
        }
        queue.async { self.reader = nil }
    }

    /// the frame shown at `time`; the nearest one when that is not read yet
    func frame(at time: Double) -> CVPixelBuffer? { lock.withLock { (frames.last { $0.time <= time + 0.002 } ?? frames.first)?.buffer } }

    func isReady(at time: Double) -> Bool { lock.withLock { covers(min(time, file.seconds)) } }

    private func covers(_ t: Double) -> Bool {
        guard let first = frames.first, let last = frames.last else { return ended }
        return (first.time <= t + 0.002 || began <= t) && (last.time + 1 / file.fps > t || ended)
    }

    private enum Step { case rest, read, start(Double) }

    private func next() -> Step {
        guard !closed else { return .rest }
        let back = playing ? 0 : 0.5
        guard let first = frames.first, let last = frames.last else { return ended && reader == nil ? .rest : reader == nil ? .start(max(0, wanted - back)) : .read }
        if wanted < first.time - 0.002, wanted < began { return .start(max(0, wanted - back)) }
        if wanted > last.time + 1.2, !ended { return .start(max(0, wanted - back)) }
        if ended { return .rest }
        let ahead = frames.reduce(0) { $0 + ($1.time > wanted ? 1 : 0) }
        return ahead >= (playing ? 6 : 2) ? .rest : .read
    }

    private func work() {
        while true {
            lock.lock()
            let step = next()
            if case .rest = step {
                busy = false
                if closed { reader = nil }
                lock.unlock()
                return
            }
            lock.unlock()
            autoreleasepool {
                switch step {
                case .rest: break
                case .start(let t):
                    reader = nil
                    let fresh = file.reader(from: t, side: side)
                    lock.withLock {
                        frames = []
                        began = t
                        ended = fresh == nil
                    }
                    reader = fresh
                case .read:
                    let got = reader?.next()
                    var tell = false
                    lock.withLock {
                        guard !closed else { return }
                        let was = !frames.isEmpty && covers(wanted)
                        if let got { frames.append(got) } else {
                            ended = true
                            reader = nil
                        }
                        // behind the playhead only what stepping back needs
                        let keep = playing ? 1 : 16
                        if let now = frames.lastIndex(where: { $0.time <= wanted + 0.002 }), now > keep {
                            frames.removeFirst(now - keep)
                            began = frames[0].time
                        }
                        tell = !was && covers(wanted)
                    }
                    if tell { arrived() }
                }
            }
        }
    }
}
