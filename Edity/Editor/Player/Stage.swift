import SwiftUI

/// The picture with everything that lies over it.
struct Stage: View {
    let model: EditorModel
    @Bindable var stage: StageState
    var full = false

    var body: some View {
        ZStack {
            if model.project.clips.isEmpty { StageEmpty(model: model) } else if stage.boxes.isEmpty, stage.isFit {
                // where the picture will be, until its first frame is read
                RoundedRectangle(cornerRadius: full ? 0 : 20, style: .continuous).fill(full ? Color.clear : .n200).aspectRatio(model.project.aspectRatio.frame.width / model.project.aspectRatio.frame.height, contentMode: .fit)
            }
            StagePicture(model: model, stage: stage, corner: full ? 0 : 20).opacity(model.project.clips.isEmpty ? 0 : 1).allowsHitTesting(!model.project.clips.isEmpty)
            if !full { StageLines(model: model, stage: stage) }
            if model.picking {
                Text("แตะบนภาพตรงสีที่จะลบ").font(.app(.small, .medium)).foregroundStyle(.white).padding(.horizontal, 16).frame(minHeight: 36).background(.ink, in: .capsule).padding(.top, 8).frame(maxHeight: .infinity, alignment: .top).allowsHitTesting(false)
            }
            if !stage.isFit {
                Button {
                    withAnimation(.move) { stage.fit() }
                    model.redraw?()
                } label: {
                    Text(stage.label).font(.app(.small, .medium)).monospacedDigit().foregroundStyle(.ink).padding(.horizontal, 14).frame(height: 34).background(.white, in: .capsule).lift().frame(minHeight: Metrics.touch)
                }
                .buttonStyle(Press()).accessibilityLabel("ซูมภาพอยู่ \(stage.label) กดเพื่อกลับไปพอดีจอ")
                .padding(6).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            }
        }
        .clipped()
    }
}

/// Before the first clip: where the picture will be, and the way to bring one.
private struct StageEmpty: View {
    let model: EditorModel
    var body: some View {
        let s = model.project.aspectRatio.frame
        Button { model.panel = .media } label: {
            VStack(spacing: 12) {
                Duo(.upload, 34)
                Text("เพิ่มคลิป").font(.app(.lead, .semibold)).foregroundStyle(.ink).lineLimit(1).minimumScaleFactor(0.6)
                // the panel of files says the same
                if model.panel == .timeline {
                    // on a low screen the frame is narrow: a short line, or none, rather than a cut one
                    ViewThatFits(in: .vertical) {
                        Text("วิดีโอ เสียง หรือรูป แนะนำแนวตั้ง 9:16 ไฟล์อยู่ในเครื่องคุณ").fixedSize(horizontal: false, vertical: true)
                        Text("วิดีโอ เสียง หรือรูป").fixedSize(horizontal: false, vertical: true)
                        Color.clear.frame(height: 0)
                    }
                    .font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.center)
                }
            }
            .padding(12).frame(maxWidth: .infinity, maxHeight: .infinity).background(.white.opacity(0.8), in: .rect(cornerRadius: 20, style: .continuous)).contentShape(.rect)
        }
        .buttonStyle(Press())
        .aspectRatio(s.width / s.height, contentMode: .fit)
    }
}
