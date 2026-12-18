import AVFoundation
import SwiftUI

/// A voice over the clip: the picture runs without sound while one speaks, and the recording lands where it began.
/// Recorded as 48 kHz mono WAV, as on Android, so it starts on the exact sample it was placed at.
@MainActor @Observable
final class VoiceRecorder {
    private(set) var recording = false
    /// the microphone is being switched on; on a Bluetooth headset this can take a moment
    private(set) var opening = false
    /// being put on the timeline
    private(set) var keeping = false
    private(set) var seconds = 0.0
    /// 0 to 1
    private(set) var level = 0.0
    var trouble: String?

    @ObservationIgnored private let model: EditorModel
    @ObservationIgnored private var recorder: AVAudioRecorder?
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var at = 0.0
    @ObservationIgnored private var attempt = 0
    private static let name = "เสียงพากย์"

    init(model: EditorModel) { self.model = model }

    /// asks for the microphone the first time, then starts
    func start() async {
        guard !recording, !keeping, !opening else { return }
        trouble = nil
        switch AVAudioApplication.shared.recordPermission {
        case .granted: break
        case .denied:
            trouble = "ยังไม่ได้อนุญาตให้ใช้ไมโครโฟน เปิดได้ที่ การตั้งค่า > Edity > ไมโครโฟน"
            return
        default:
            guard await AVAudioApplication.requestRecordPermission() else {
                trouble = "ยังไม่ได้อนุญาตให้ใช้ไมโครโฟน เปิดได้ที่ การตั้งค่า > Edity > ไมโครโฟน"
                return
            }
        }
        model.pause()
        attempt += 1
        let mine = attempt
        opening = true
        // switching the session on waits for the audio system, so it never runs on the main thread;
        // if it has not answered in a few seconds the editor gives up and says so, and a late answer is thrown away
        let late = Task { [weak self] in
            try? await Task.sleep(for: .seconds(6))
            guard let self, !Task.isCancelled, self.attempt == mine, self.opening else { return }
            self.attempt += 1
            self.opening = false
            self.trouble = "ไมโครโฟนยังไม่ตอบ ลองใหม่อีกครั้ง หรือถอดหูฟังบลูทูธแล้วลองดู"
        }
        let opened = await Task.detached { Self.open() }.value
        late.cancel()
        guard attempt == mine else {
            if case .success(let box) = opened { Self.close(box.recorder, keep: false) }
            return
        }
        opening = false
        switch opened {
        case .success(let box): recorder = box.recorder
        case .failure:
            trouble = "เปิดไมโครโฟนไม่ได้ ปิดแอปอื่นที่ใช้ไมค์อยู่แล้วลองใหม่"
            return
        }
        at = model.time >= model.length - 0.05 ? model.length : model.time
        recording = true
        seconds = 0
        if model.length > at + 0.05 {
            model.quietPlay = true
            model.play()
        }
        watch = Task { [weak self] in
            while let self, let r = self.recorder, !Task.isCancelled {
                // a call or another app can end the recording: what was said is kept
                guard r.isRecording else { self.finish(); return }
                r.updateMeters()
                let db = Double(r.averagePower(forChannel: 0))
                self.level = max(self.level * 0.8, min(1, max(0, (db + 50) / 50)))
                self.seconds = r.currentTime
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
    }

    func stop() {
        // closing the panel while the microphone is still opening: its late answer is thrown away
        if opening { attempt += 1; opening = false }
        if recording { finish(byItself: false) }
    }

    private func finish(byItself: Bool = true) {
        watch?.cancel()
        watch = nil
        guard let r = recorder else { return }
        let length = r.currentTime
        recorder = nil
        recording = false
        level = 0
        model.pause()
        model.quietPlay = false
        Self.close(r, keep: length > 0.2)
        if length > 0.2 {
            Task { await keep(r.url) }
        } else {
            trouble = byItself ? "ไมโครโฟนหยุดอัดเองก่อนได้เสียง ลองใหม่อีกครั้ง" : "อัดสั้นเกินไป กดอัดแล้วพูดสักครู่ก่อนกดหยุด"
        }
    }

    // MARK: the audio session, away from the main thread

    private struct Opened: @unchecked Sendable { let recorder: AVAudioRecorder }

    nonisolated private static func open() -> Result<Opened, Error> {
        let file = FileManager.default.temporaryDirectory.appending(path: "voice-\(UUID().uuidString.prefix(8)).wav")
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 48_000, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false]
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
            try session.setActive(true)
            let r = try AVAudioRecorder(url: file, settings: settings)
            r.isMeteringEnabled = true
            guard r.prepareToRecord(), r.record() else { throw CancellationError() }
            return .success(Opened(recorder: r))
        } catch {
            try? FileManager.default.removeItem(at: file)
            return .failure(error)
        }
    }

    /// stops the recording and gives the session back to playing; the file is removed unless it is kept
    nonisolated private static func close(_ r: AVAudioRecorder, keep: Bool) {
        r.stop()
        if !keep { try? FileManager.default.removeItem(at: r.url) }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    /// puts a finished recording on the timeline where it began
    func keep(_ url: URL, at start: Double? = nil) async {
        if let start { at = start }
        keeping = true
        defer { keeping = false }
        let n = model.project.assets.filter { $0.name.hasPrefix(Self.name) }.count + 1
        do {
            let a = try await MediaFile.take(url, name: "\(Self.name) \(n)", move: true).asset
            var c = TimelineOps.audioClip(a, at: at)
            c.role = "voice"
            model.commit(select: [c.id]) { TimelineOps.add(TimelineOps.add($0, asset: a), c) }
            model.say("วางเสียงที่อัดลงไทม์ไลน์แล้ว", .good)
        } catch {
            try? FileManager.default.removeItem(at: url)
            trouble = (error as? APIError)?.message ?? "เก็บเสียงที่อัดไม่สำเร็จ พื้นที่ในเครื่องอาจเต็ม"
        }
    }
}
