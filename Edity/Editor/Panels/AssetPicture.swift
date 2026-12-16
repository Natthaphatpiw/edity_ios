import SwiftUI

/// A small picture of a file of the project: a frame of a video, the picture itself, or a sign for sound.
struct AssetPicture: View {
    let asset: MediaAsset
    @State private var image: CGImage?
    private static let film: NSCache<NSString, CGImage> = { let c = NSCache<NSString, CGImage>(); c.countLimit = 120; return c }()

    var body: some View {
        Color.n100
            .overlay {
                if let image { Image(decorative: image, scale: 1).resizable().scaledToFill() } else if asset.isAudio { Image(systemName: "waveform").font(.fixed(22)).foregroundStyle(.muted) } else { Duo(.image, 24).opacity(0.4) }
            }
            .clipped()
            .task(id: asset.id) {
                if let hit = Self.film.object(forKey: asset.id as NSString) { image = hit; return }
                guard !asset.isAudio, let made = await Filmstrips.one(asset) else { return }
                Self.film.setObject(made, forKey: asset.id as NSString)
                image = made
            }
    }
}
