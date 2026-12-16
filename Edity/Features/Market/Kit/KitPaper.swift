import SwiftUI

/// The kit on one long page of A4 width, for an email or a meeting.
@MainActor enum KitPaper {
    static func make(_ kit: PublicMediaKit) async -> URL? {
        // a picture that is not in memory would come out empty: the renderer does not wait
        await withTaskGroup(of: Void.self) { g in for a in [kit.creator.avatar].compactMap({ $0 }) + kit.topClips.map(\.thumb) where !a.isEmpty { g.addTask { _ = await Pictures.shared.load(a) } } }
        return PaperFile.make("media-kit-\(kit.creator.handle).pdf") { KitPage(kit: kit, use: .paper) }
    }
}
