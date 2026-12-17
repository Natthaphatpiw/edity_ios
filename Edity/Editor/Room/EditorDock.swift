import SwiftUI

/// Every tool along the bottom. The open one is ink; pressing it again brings the timeline back.
struct EditorDock: View {
    let model: EditorModel
    private struct Tool: Identifiable { let label: String, icon: DuoIcon, panel: EditorPanel?; var id: String { label } }
    private static let tools = [
        Tool(label: "คลิป", icon: .scissors, panel: .media), Tool(label: "ข้อความ", icon: .text, panel: .text), Tool(label: "ซับ", icon: .caption, panel: .captions), Tool(label: "อัตโนมัติ", icon: .bolt, panel: .chat),
        Tool(label: "เสียง", icon: .music, panel: .sound), Tool(label: "ฟิลเตอร์", icon: .filter, panel: .filter), Tool(label: "แก้สี", icon: .sliders, panel: nil), Tool(label: "ขนาด", icon: .resize, panel: .size),
        Tool(label: "สติกเกอร์", icon: .sticker, panel: .stickers), Tool(label: "เอฟเฟกต์", icon: .effects, panel: .effects), Tool(label: "ทรานสิชัน", icon: .transition, panel: .transitions), Tool(label: "ซ้อนคลิป", icon: .overlay, panel: .overlay),
        Tool(label: "พื้นหลัง", icon: .backdrop, panel: .backdrop), Tool(label: "ภาพ AI", icon: .image, panel: .pictures),
    ]

    private var open: String? { Self.tools.first { t in t.panel.map { $0 == model.panel } ?? (model.panel == .clip && model.tab == .adjust) }?.id }

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(spacing: 2) {
                    ForEach(Self.tools) { t in
                        let on = t.id == open
                        Button {
                            Haptic.pick()
                            model.endGesture()
                            if on { model.panel = .timeline } else if let p = t.panel { model.panel = p } else { model.openColour() }
                        } label: {
                            VStack(spacing: 3) {
                                Duo(t.icon, 24, onInk: on)
                                Text(t.label).font(.fixed(12, .medium)).lineLimit(1).fixedSize()
                            }
                            .foregroundStyle(on ? .white : .ink).padding(.horizontal, 6).frame(minWidth: 68, minHeight: 56).background(on ? Color.ink : .clear, in: .rect(cornerRadius: 22, style: .continuous)).contentShape(.rect)
                        }
                        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : []).accessibilityShowsLargeContentViewer { Duo(t.icon, 60); Text(t.label) }.id(t.id)
                    }
                }
                .padding(6)
            }
            .scrollIndicators(.hidden)
            .onChange(of: open) { _, now in if let now { withAnimation(.move) { reader.scrollTo(now, anchor: .center) } } }
        }
        .background(.white, in: .rect(cornerRadius: 28, style: .continuous)).clipShape(.rect(cornerRadius: 28, style: .continuous)).lift()
        .accessibilityElement(children: .contain).accessibilityLabel("เครื่องมือของห้องตัดต่อ")
    }
}
