import AVKit
import SwiftUI

/// The clip with the system's own controls, and under it the moments that have a comment. It stays in sight while comments are read and written.
struct ReviewPlayer: View {
    let desk: ReviewDesk
    /// how much of the screen it may take; the words under it need their share
    let tall: CGFloat

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Color.ink
                InlinePlayer(player: desk.player)
                ClipWaiting(player: desk.player) { EmptyView() }
                if desk.lost {
                    // the picture gets narrow when the words around it are large
                    ViewThatFits { lost; lost.dynamicTypeSize(...DynamicTypeSize.xLarge) }.frame(maxWidth: .infinity, maxHeight: .infinity).background(.ink)
                }
            }
            .aspectRatio(desk.shape, contentMode: .fit).frame(maxHeight: tall).clipShape(.rect(cornerRadius: 20, style: .continuous))
            if !desk.current.isEmpty, desk.duration > 0 { pins.padding(.horizontal, Metrics.gutter + 8) }
        }
        .frame(maxWidth: Metrics.column)
    }

    private var lost: some View {
        VStack(spacing: 10) { Text("เล่นคลิปไม่ได้").font(.app(.small)).foregroundStyle(.white); ActionButton("โหลดใหม่", style: .line) { await desk.reload() } }.padding(6)
    }

    private var pins: some View {
        GeometryReader { g in
            let w = g.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.n300).frame(height: 4)
                Capsule().fill(.n700).frame(width: w * min(1, desk.now / desk.duration), height: 4)
                ForEach(desk.current) { c in
                    Button { desk.seek(c.timeSec) } label: {
                        Circle().fill(c.resolved ? Color.good : .skyDeep).frame(width: 14, height: 14).overlay(Circle().strokeBorder(.white, lineWidth: 2.5).padding(-2.5)).frame(width: 36, height: 44).contentShape(.rect)
                    }
                    .buttonStyle(Press()).position(x: w * min(0.98, max(0.02, c.timeSec / desk.duration)), y: 22)
                    .accessibilityLabel("ไปที่ \(Fmt.clock(c.timeSec)) \(c.text)")
                }
            }
            .frame(height: 44)
        }
        .frame(height: 44)
        .accessibilityElement(children: .contain).accessibilityLabel("จุดที่มีคอมเมนต์")
    }
}

/// SwiftUI's own player has no button for the full screen
private struct InlinePlayer: UIViewControllerRepresentable {
    let player: AVPlayer
    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let c = AVPlayerViewController()
        c.player = player
        c.allowsPictureInPicturePlayback = false
        c.view.backgroundColor = .clear
        return c
    }
    func updateUIViewController(_ c: AVPlayerViewController, context: Context) { if c.player !== player { c.player = player } }
}
