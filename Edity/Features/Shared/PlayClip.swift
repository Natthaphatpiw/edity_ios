import AVKit
import SwiftUI

/// A clip to play over the screen; `.plays($clip)` shows it in the system player.
struct PlayClip: Identifiable, Equatable {
    let url: URL
    var id: URL { url }
    init?(_ address: String?) { guard let address, !address.isEmpty, let u = Hosts.media(address) else { return nil }; url = u }
}

extension View {
    func plays(_ clip: Binding<PlayClip?>) -> some View { fullScreenCover(item: clip) { WholeScreen(url: $0.url) } }
}

/// Over a player that was asked to play and waits for the line. The system's own spinner hides with its controls, so a slow start looked like a broken clip.
/// The cover stays until the first moment it really plays.
struct ClipWaiting<Cover: View>: View {
    let player: AVPlayer
    @ViewBuilder var cover: Cover
    @State private var waiting = false
    @State private var began = false

    var body: some View {
        ZStack {
            if waiting {
                if !began { cover }
                ProgressView().controlSize(.large).tint(.white).padding(16).background(.black.opacity(0.55), in: .circle).accessibilityLabel("กำลังโหลดคลิป")
            }
        }
        .allowsHitTesting(false)
        .onReceive(player.publisher(for: \.timeControlStatus).receive(on: RunLoop.main)) { now in
            waiting = now == .waitingToPlayAtSpecifiedRate
            if now == .playing { began = true }
        }
    }
}

private struct WholeScreen: View {
    @State private var player: AVPlayer
    init(url: URL) { _player = State(initialValue: AVPlayer(url: url)) }
    var body: some View { ZStack { FullPlayer(player: player).ignoresSafeArea(); ClipWaiting(player: player) { EmptyView() } } }
}

private struct FullPlayer: UIViewControllerRepresentable {
    let player: AVPlayer
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        let c = AVPlayerViewController()
        c.player = player
        player.play()
        return c
    }
    func updateUIViewController(_ c: AVPlayerViewController, context: Context) {}
    static func dismantleUIViewController(_ c: AVPlayerViewController, coordinator: ()) { c.player?.pause() }
}
