import AVKit
import SwiftUI

/// A clip in its own shape: the cover first, the system player after a tap, so nothing is fetched before it is wanted.
struct ClipPlayer: View {
    let video: CreatorVideo
    var tallest: CGFloat = 440
    @State private var player: AVPlayer?
    private var shape: CGFloat { video.width > 0 && video.height > 0 ? min(16 / 9, max(9 / 16, video.width / video.height)) : 9 / 16 }

    var body: some View {
        ZStack {
            Color.ink
            if let player { VideoPlayer(player: player) } else {
                ClipCover(video)
                Button(action: start) { Image(systemName: "play.fill").font(.system(size: 24)).foregroundStyle(.ink).frame(width: 64, height: 64).background(.white, in: .circle).lift().frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.rect) }
                    .buttonStyle(Press()).accessibilityLabel("เล่นคลิป \(video.title)")
            }
        }
        .aspectRatio(shape, contentMode: .fit).frame(maxHeight: tallest).clipShape(.rect(cornerRadius: 24, style: .continuous)).frame(maxWidth: .infinity)
        .onDisappear { player?.pause() }
        .onChange(of: video.id) { player?.pause(); player = nil }
    }

    private func start() {
        guard let url = Hosts.media(video.url) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        let p = AVPlayer(url: url)
        player = p
        p.play()
    }
}
