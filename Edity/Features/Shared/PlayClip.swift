import AVKit
import SwiftUI

/// A clip to play over the screen; `.plays($clip)` shows it in the system player.
struct PlayClip: Identifiable, Equatable {
    let url: URL
    var id: URL { url }
    init?(_ address: String?) { guard let address, !address.isEmpty, let u = Hosts.media(address) else { return nil }; url = u }
}

extension View {
    func plays(_ clip: Binding<PlayClip?>) -> some View { fullScreenCover(item: clip) { FullPlayer(url: $0.url).ignoresSafeArea() } }
}

private struct FullPlayer: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        let c = AVPlayerViewController()
        c.player = AVPlayer(url: url)
        c.player?.play()
        return c
    }
    func updateUIViewController(_ c: AVPlayerViewController, context: Context) {}
    static func dismantleUIViewController(_ c: AVPlayerViewController, coordinator: ()) { c.player?.pause() }
}
