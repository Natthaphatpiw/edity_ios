import Testing
@testable import Edity
import Foundation
import AVFoundation

struct EditorTests {
    @Test func easing() { #expect(EditorChecks.easing() == []) }
    @Test func animationsTransitionsAndMotion() { #expect(EditorChecks.moves() == []) }
    @Test func keyframesCurvesAndNoise() { #expect(EditorChecks.keys() == []) }
    @Test func timelineRules() { #expect(EditorChecks.timeline() == []) }
    @Test func timelineClock() { #expect(EditorChecks.clock() == []) }
}

extension MediaFolder {
/// A finished voice recording lands on the timeline where it began, named in order, and can be undone.
@MainActor struct VoiceOverTests {
    @Test func recordingLandsWhereItBegan() async throws {
        let tmp = FileManager.default.temporaryDirectory.appending(path: "voice-test-\(UUID().uuidString.prefix(6)).wav")
        let format = try #require(AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 48_000, channels: 1, interleaved: true))
        do {
            let file = try AVAudioFile(forWriting: tmp, settings: format.settings, commonFormat: .pcmFormatInt16, interleaved: true)
            let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 48_000))
            buffer.frameLength = 48_000
            for i in 0..<48_000 { buffer.int16ChannelData![0][i] = Int16(sin(Double(i) * 2 * .pi * 440 / 48_000) * 8_000) }
            try file.write(from: buffer)
        }
        let model = EditorModel(TimelineOps.create("พากย์"))
        let voice = VoiceRecorder(model: model)
        await voice.keep(tmp, at: 2.5)
        #expect(voice.trouble == nil)
        let a = try #require(model.project.assets.first)
        #expect(a.kind == .audio)
        #expect(a.name == "เสียงพากย์ 1")
        #expect(abs(a.duration - 1) < 0.01)
        let c = try #require(model.project.clips.first)
        #expect(c.role == "voice")
        #expect(abs(c.start - 2.5) < 0.0001)
        #expect(!FileManager.default.fileExists(atPath: tmp.path()))
        // the second take is numbered after the first
        let tmp2 = FileManager.default.temporaryDirectory.appending(path: "voice-test-b.wav")
        try FileManager.default.copyItem(at: AssetFiles.url(a)!, to: tmp2)
        await voice.keep(tmp2, at: 0)
        #expect(model.project.assets.map(\.name).sorted() == ["เสียงพากย์ 1", "เสียงพากย์ 2"])
        model.undo()
        #expect(model.project.clips.count == 1)
    }
}
}
