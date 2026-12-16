import SwiftUI

/// The settings of the picked clip, or of the whole project when nothing is picked.
struct ClipPanel: View {
    let model: EditorModel

    var body: some View {
        if let c = model.clip {
            let tabs = ClipTab.of(c), tab = tabs.contains(model.tab) ? model.tab : tabs[0]
            VStack(spacing: 0) {
                ToolPanel(kind(c), model, scrolls: false) {
                    if tabs.count > 1 {
                        ScrollViewReader { reader in
                            ScrollView(.horizontal) {
                                HStack(spacing: 8) { ForEach(tabs) { t in Chip(t.label, on: t == tab) { model.tab = t }.id(t) } }.padding(.horizontal, 16).padding(.vertical, 4)
                            }
                            .scrollIndicators(.hidden)
                            .onAppear { reader.scrollTo(tab, anchor: .center) }
                            .onChange(of: tab) { withAnimation(.move) { reader.scrollTo(tab, anchor: .center) } }
                        }
                    }
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 18) {
                            if c.isImage { SlotFill(model: model, clip: c) }
                            if let note = c.aiNote { Text("น้อง Edity ใส่ให้: \(note)").font(.app(.small)).foregroundStyle(.skyInk).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous)) }
                            switch tab {
                            case .basic: BasicTab(model: model, clip: c)
                            case .text: TextTab(model: model, clip: c)
                            case .audio: AudioTab(model: model, clip: c)
                            case .speed: SpeedTab(model: model, clip: c)
                            case .animation: AnimationTab(model: model, clip: c)
                            case .adjust: AdjustTab(model: model, clip: c)
                            }
                        }
                        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 28).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .id("\(c.id)-\(tab.rawValue)")
                }
            }
        }
    }

    private func kind(_ c: Clip) -> String { c.isVideo ? "วิดีโอ" : c.isImage ? "รูปภาพ" : c.isText ? "ข้อความ" : c.isAudio ? "เสียง" : c.isSticker ? "สติกเกอร์" : "เอฟเฟกต์" }
}

extension EditorModel {
    /// a slider's drag on one clip
    func slide(_ id: String, _ edit: (inout Clip) -> Void) { change(id, live: true, edit) }
}

/// A slider bound to a plain value of the clip.
struct ClipSlider: View {
    let model: EditorModel
    let clip: Clip
    let label: String
    let value: Double
    let range: ClosedRange<Double>
    var step = 0.01
    let shown: (Double) -> String
    let write: (inout Clip, Double) -> Void

    init(_ model: EditorModel, _ clip: Clip, _ label: String, _ value: Double, _ range: ClosedRange<Double>, step: Double = 0.01, shown: @escaping (Double) -> String, write: @escaping (inout Clip, Double) -> Void) {
        (self.model, self.clip, self.label, self.value, self.range, self.step, self.shown, self.write) = (model, clip, label, value, range, step, shown, write)
    }

    var body: some View {
        EditSlider(label, value, range, step: step, shown: shown, began: { model.beginGesture() }, ended: { model.endGesture() }) { v in model.slide(clip.id) { write(&$0, v) } }
    }
}
