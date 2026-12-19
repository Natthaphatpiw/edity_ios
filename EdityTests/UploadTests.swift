import AVFoundation
import CryptoKit
import Foundation
import Testing
@testable import Edity

/// Files to a store and back, against the local API and its stand-in for the store. It runs only when asked, with the session token of a test account:
///
///     TEST_RUNNER_EDITY_UPLOAD=<token> xcodebuild test … -only-testing:EdityTests/UploadTests
///
/// Alone, because other tests answer in the server's place. The app must talk to a server on this Mac (`defaults write com.edity.app EdityAPI http://localhost:…`).
@MainActor @Suite(.serialized, .enabled(if: ProcessInfo.processInfo.environment["EDITY_UPLOAD"] != nil)) struct UploadTests {
    init() throws {
        try #require(Hosts.api.host() == "localhost")
        Keychain.write(.api, ProcessInfo.processInfo.environment["EDITY_UPLOAD"])
    }

    private func file(_ bytes: Int) throws -> (URL, SHA256.Digest) {
        let d = Data((0..<bytes / 8).flatMap { _ in withUnsafeBytes(of: UInt64.random(in: 0...UInt64.max)) { Array($0) } })
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString + ".mp4")
        try d.write(to: f)
        return (f, SHA256.hash(data: d))
    }
    private func back(_ address: String) async throws -> SHA256.Digest {
        var seen: [Double] = []
        let (f, type) = try await FilePieces.fetch(try #require(Hosts.media(address))) { seen.append($0) }
        defer { try? FileManager.default.removeItem(at: f) }
        #expect(type == "video/mp4")
        try await Task.sleep(for: .milliseconds(100))
        #expect(seen.last == 1 && seen == seen.sorted())
        return SHA256.hash(data: try Data(contentsOf: f, options: .mappedIfSafe))
    }

    @Test func aSmallFileGoesWhole() async throws {
        let (f, was) = try file(1 << 20)
        var seen: [Double] = []
        let url = try await Upload.file(f, as: .video, name: "คลิปของฉัน one.mp4") { seen.append($0) }
        #expect(url.hasPrefix(Hosts.api.absoluteString + "/v1/files/") && url.hasSuffix(".mp4"))
        #expect(try await back(url) == was)
        try await Task.sleep(for: .milliseconds(100))
        #expect(seen.last == 1)
    }

    @Test func aLongUploadGoesOnAfterTheAppWasClosed() async throws {
        let (f, was) = try file(70 << 20)
        let held = URL.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        let first = Task { try await Upload.file(f, as: .video, held: held) { p in if p > 0.3 { Self.stop?() } } }
        Self.stop = { first.cancel() }
        await #expect(throws: (any Error).self) { try await first.value }
        Self.stop = nil
        let note = try String(contentsOf: held, encoding: .utf8)
        var seen: [Double] = []
        let url = try await Upload.file(f, as: .video, held: held) { seen.append($0) }
        // it went on from where it was, with the same file in the store, and the note is gone
        #expect((seen.first ?? 0) > 0.2)
        #expect(note.contains(String(url.split(separator: "/").last ?? "?")))
        #expect(!FileManager.default.fileExists(atPath: held.path()))
        #expect(try await back(url) == was)
    }
    private static var stop: (() -> Void)?

    @Test func aNoteTheServerDoesNotKnowStartsAgain() async throws {
        let (f, was) = try file(17 << 20)
        let held = URL.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        try Data(#"{"url":"http://localhost/x","ticket":"old.ticket","partSize":8388608,"size":\#(17 << 20),"since":\#(Date.now.timeIntervalSinceReferenceDate)}"#.utf8).write(to: held)
        #expect(try await back(try await Upload.file(f, as: .video, held: held)) == was)
    }

    @Test func aFileThatIsGoneSaysSoAtOnce() async throws {
        let from = try #require(Hosts.media("/v1/files/edity-dev/videos/nobody/none.mp4")), start = Date.now
        await #expect { try await FilePieces.fetch(from) } throws: { (400..<500).contains($0.api?.status ?? 0) }
        #expect(Date.now.timeIntervalSince(start) < 5)
    }

    /// TEST_RUNNER_EDITY_HUSH is the address of a file whose server goes silent once and keeps the line open
    @Test(.enabled(if: ProcessInfo.processInfo.environment["EDITY_HUSH"] != nil)) func aLineThatGoesSilentIsLeftForANewOne() async throws {
        let from = try #require(URL(string: ProcessInfo.processInfo.environment["EDITY_HUSH"] ?? "")), start = Date.now
        let got = try await FilePieces.fetch(from).file
        defer { try? FileManager.default.removeItem(at: got) }
        #expect(try Data(contentsOf: got).count == 20 << 20)
        #expect(Date.now.timeIntervalSince(start) < 12)
    }

    /// the same server sends its first answer at 80 KB a second
    @Test(.enabled(if: ProcessInfo.processInfo.environment["EDITY_SLOW"] != nil)) func aLineThatStaysSlowIsLeftForANewOne() async throws {
        let from = try #require(URL(string: ProcessInfo.processInfo.environment["EDITY_SLOW"] ?? "")), start = Date.now
        let got = try await FilePieces.fetch(from).file
        defer { try? FileManager.default.removeItem(at: got) }
        #expect(try Data(contentsOf: got).count == 20 << 20)
        #expect(Date.now.timeIntervalSince(start) < 12)
    }

    @Test func whatIsNotAllowedSaysWhy() async throws {
        let (f, _) = try file(1 << 10)
        await #expect { try await Upload.file(f, as: .image, name: "a.exe", type: "application/zip") } throws: { $0.api?.status == 400 && $0.api?.message.isEmpty == false }
        await #expect { try await Upload.file(f, as: .project("somebody_else")) } throws: { $0.api?.code == "account" }
    }

    /// the phone's own player opens the API's address, whether the API sends the file itself or points to the store: TEST_RUNNER_EDITY_CLIP is the address of a stored clip
    @Test(.enabled(if: ProcessInfo.processInfo.environment["EDITY_CLIP"] != nil)) func aStoredClipPlaysFromItsAddress() async throws {
        let address = try #require(Hosts.media(ProcessInfo.processInfo.environment["EDITY_CLIP"]))
        let clip = AVURLAsset(url: address), length = try await clip.load(.duration).seconds
        #expect(length > 1)
        let (frame, _) = try await AVAssetImageGenerator(asset: clip).image(at: CMTime(seconds: 1, preferredTimescale: 600))
        #expect(frame.width > 0)
        // and brought onto the phone, it is the same clip
        let here = try await FilePieces.fetch(address).file, film = here.deletingPathExtension().appendingPathExtension("mp4")
        try FileManager.default.moveItem(at: here, to: film)
        defer { try? FileManager.default.removeItem(at: film) }
        #expect(try await AVURLAsset(url: film).load(.duration).seconds == length)
    }
}
