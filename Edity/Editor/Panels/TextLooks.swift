import SwiftUI

/// Ready-made looks of text, each drawn as it comes out in the video.
struct TextLooks: View {
    let model: EditorModel
    let looks: [EditorCatalog.TextLook]
    /// a second word in the colour of a highlight, for captions
    var lit = false
    let pick: (EditorCatalog.TextLook) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 8)], spacing: 8) {
            ForEach(looks) { l in
                Button {
                    Haptic.pick()
                    pick(l)
                } label: { LookTile(look: l, lit: lit) }.buttonStyle(Press()).accessibilityLabel(l.label).accessibilityHint(l.desc)
            }
        }
    }
}

private struct LookTile: View {
    let look: EditorCatalog.TextLook
    let lit: Bool
    @State private var image: CGImage?

    var body: some View {
        Color.n700.frame(height: 58)
            .overlay { if let image { Image(decorative: image, scale: 3).resizable().scaledToFill().transition(.opacity) } }
            .clipShape(.rect(cornerRadius: 14, style: .continuous))
            .task {
                let words = lit ? "\(look.label) เน้นคำ" : look.label
                let made = await LookPrinter.shared.picture(look, words, lit: lit ? ["เน้นคำ"] : [], size: CGSize(width: 510, height: 174), ground: ColourPick.hex(.n700))
                withAnimation(.easeOut(duration: 0.12)) { image = made }
            }
    }
}
