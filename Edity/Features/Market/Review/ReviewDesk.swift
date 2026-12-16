import AVFoundation
import Observation
import SwiftUI

/// The review room at work: the clip, who is looking, the comments. What a viewer may see is decided by the server.
@MainActor @Observable
final class ReviewDesk {
    let token: String
    private(set) var room: ReviewRoomData?
    private(set) var error: String?

    let player = AVPlayer()
    /// seconds
    private(set) var now = 0.0
    private(set) var duration = 0.0
    /// width over height; an upright clip until the file says otherwise
    private(set) var shape: CGFloat = 9 / 16
    private(set) var lost = false
    @ObservationIgnored private var playing: String?
    @ObservationIgnored private var ticks: Any?

    /// what a password opened, until the app is closed
    private static var passes: [String: String] = [:]
    static var name: String { get { UserDefaults.standard.string(forKey: "review-name") ?? "" } set { UserDefaults.standard.set(newValue, forKey: "review-name") } }

    init(_ token: String) { self.token = token }
    deinit { if let ticks { player.removeTimeObserver(ticks) } }

    // MARK: the server

    func call<T: Decodable & Sendable>(_ method: String, _ path: String = "", _ body: JSONValue? = nil) async throws -> T {
        try await API.send(method, "/v1/reviews/\(token)\(path)", body, headers: Self.passes[token].map { ["X-Review-Pass": $0] } ?? [:])
    }

    func load(first: Bool = false) async {
        do { let r: ReviewRoomData = try await call("GET"); error = nil; take(r) }
        catch { if first || room == nil, let t = error.thai { self.error = t } }
    }

    /// the other side may be commenting right now
    func watch() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled else { return }
            if UIApplication.shared.applicationState == .active, room?.review != nil { await load() }
        }
    }

    func unlock(_ password: String) async throws {
        struct Answer: Decodable { var room: ReviewRoomData; var pass: String? }
        let r: Answer = try await API.send("POST", "/v1/reviews/\(token)/unlock", ["password": password])
        Self.passes[token] = r.pass
        take(r.room)
    }

    func take(_ r: ReviewRoomData) {
        let old = room
        withAnimation(.move) { room = r }
        // the link ran out or the password has to be given again: nothing plays on behind the gate
        guard let review = r.review, let stream = r.streamUrl else { stop(); playing = nil; return }
        // a signed address is new in every answer: keep the one that is playing unless the clip changed
        let same = old?.review.map { $0.round == review.round && $0.released == review.released } == true && old?.role == r.role
        if playing == nil || !same { play(stream) }
    }
    func set(_ review: ReviewLink) { room?.review = review }

    // MARK: comments

    var review: ReviewLink? { room?.review }
    var current: [ReviewComment] { (room?.comments ?? []).filter { $0.round == review?.round }.sorted { $0.timeSec < $1.timeSec } }
    var earlier: [ReviewComment] { (room?.comments ?? []).filter { $0.round < review?.round ?? 0 } }
    /// what the client asked for in this round and nobody ticked off
    var todo: [ReviewComment] { current.filter { $0.authorRole == "client" && !$0.resolved } }
    var canWrite: Bool { review?.released == false && !(room?.order.map { [.completed, .refunded, .cancelled].contains($0.status) } ?? false) }

    func pin(_ text: String, at time: Double, tag: String, name: String) async throws {
        struct Answer: Decodable { var comment: ReviewComment }
        if !name.isEmpty { Self.name = name }
        let r: Answer = try await call("POST", "/comments", ["timeSec": .number(time), "authorName": .string(name), "tag": .string(tag), "text": .string(text)])
        put(r.comment)
    }
    func tick(_ c: ReviewComment) async {
        var x = c
        x.resolved.toggle()
        put(x)
        Haptic.pick()
        do { let _: JSONValue = try await call("PATCH", "/comments/\(c.id)", ["resolved": .bool(x.resolved)]) } catch { put(c); Problem.show(error) }
    }
    private func put(_ c: ReviewComment) { withAnimation(.move) { if let i = room?.comments.firstIndex(where: { $0.id == c.id }) { room?.comments[i] = c } else { room?.comments.append(c) } } }

    // MARK: the clip

    func seek(_ t: Double) { player.pause(); player.seek(to: CMTime(seconds: t, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero); now = t; Haptic.tap() }
    func stop() { player.pause() }

    /// the address runs out after a while: asks for a new one
    func reload() async { playing = nil; lost = false; await load() }

    private func play(_ address: String) {
        guard let url = Hosts.media(address) else { lost = true; return }
        playing = address
        lost = false
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        if ticks == nil { ticks = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 5), queue: .main) { [weak self] t in MainActor.assumeIsolated { guard let self, t.seconds.isFinite else { return }; self.now = t.seconds } } }
        Task {
            do {
                let d = try await item.asset.load(.duration)
                let track = try await item.asset.loadTracks(withMediaType: .video).first
                guard playing == address else { return }
                duration = d.seconds.isFinite ? d.seconds : 0
                if let (size, turn) = try await track?.load(.naturalSize, .preferredTransform) { let r = CGRect(origin: .zero, size: size).applying(turn); if r.height != 0 { shape = abs(r.width / r.height) } }
            } catch { if playing == address { lost = true } }
        }
    }
}
