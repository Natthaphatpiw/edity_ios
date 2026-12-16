import SwiftUI

/// The logo of a channel (TikTok, Instagram…), from `Resources/Platforms`.
struct PlatformMark: View {
    let platform: SocialPlatform
    var size: CGFloat = 18
    init(_ platform: SocialPlatform, _ size: CGFloat = 18) { self.platform = platform; self.size = size }

    var body: some View {
        if let image = UIImage(named: platform == .youtube ? "yt" : platform.rawValue) ?? UIImage(named: "\(platform == .youtube ? "yt" : platform.rawValue).png") {
            Image(uiImage: image).resizable().scaledToFit().frame(width: size, height: size).clipShape(.rect(cornerRadius: size * 0.22, style: .continuous)).accessibilityLabel(Labels.platforms[platform])
        }
    }
}

/// several logos in a row
struct PlatformMarks: View {
    let platforms: [SocialPlatform]
    var size: CGFloat = 18
    init(_ platforms: [SocialPlatform], _ size: CGFloat = 18) { self.platforms = platforms; self.size = size }
    var body: some View { HStack(spacing: 5) { ForEach(platforms) { PlatformMark($0, size) } }.accessibilityElement(children: .combine) }
}
