import SwiftUI

/// Puts words on the clipboard and says so on the spot: whatever was pressed shows a tick for a moment.
struct Copier<Face: View>: View {
    let text: String
    @ViewBuilder var face: (_ copied: Bool) -> Face
    @State private var copied = 0
    init(_ text: String, @ViewBuilder face: @escaping (Bool) -> Face) { self.text = text; self.face = face }

    var body: some View {
        Button {
            UIPasteboard.general.string = text
            copied += 1
            AccessibilityNotification.Announcement("คัดลอกแล้ว").post()
        } label: { face(copied > 0) }
            .task(id: copied) {
                guard copied > 0 else { return }
                try? await Task.sleep(for: .seconds(1.5))
                if !Task.isCancelled { copied = 0 }
            }
    }
}

/// "คัดลอกลิงก์" as a pill; both words take the room, so the pill keeps its width
struct CopyButton: View {
    let title: String
    let text: String
    var style: PillStyle
    init(_ title: String, _ text: String, style: PillStyle = .line) { self.title = title; self.text = text; self.style = style }
    var body: some View {
        Copier(text) { done in
            HStack(spacing: 8) {
                Image(systemName: done ? "checkmark" : "doc.on.doc").frame(width: 18).accessibilityHidden(true)
                ZStack { Text(title).opacity(done ? 0 : 1).accessibilityHidden(done); Text("คัดลอกแล้ว").opacity(done ? 1 : 0).accessibilityHidden(!done) }
            }
        }
        .buttonStyle(style)
    }
}

/// only the symbol, at the end of a line: the words come beside the tick while it stands there
struct CopyIcon: View {
    let label: String
    let text: String
    init(_ label: String, _ text: String) { self.label = label; self.text = text }
    var body: some View {
        Copier(text) { done in
            HStack(spacing: 6) {
                Image(systemName: done ? "checkmark" : "doc.on.doc").font(.system(size: 16, weight: .medium))
                if done { Text("คัดลอกแล้ว").font(.app(.small, .medium)).fixedSize() }
            }
            .foregroundStyle(done ? .good : .ink).frame(minWidth: Metrics.touch, minHeight: Metrics.touch).contentShape(.rect)
        }
        .buttonStyle(Press()).accessibilityLabel(label)
    }
}
