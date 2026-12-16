import SwiftUI

/// The shape of the video.
struct SizePanel: View {
    let model: EditorModel
    var body: some View {
        ToolPanel("ขนาด", model) {
            PanelHint("คลิปบนไทม์ไลน์ปรับตามสัดส่วนที่เลือกทันที")
            ShapePick(model: model)
        }
    }
}

struct ShapePick: View {
    let model: EditorModel
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
            ForEach(AspectRatio.shapes, id: \.0) { shape, label in
                let on = model.project.aspectRatio == shape, s = shape.frame, k = 34 / max(s.width, s.height)
                Button {
                    Haptic.pick()
                    model.commit { var p = $0; p.aspectRatio = shape; return p }
                } label: {
                    VStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(on ? .white : .ink, lineWidth: 2).frame(width: s.width * k, height: s.height * k).frame(height: 36)
                        Text(label).font(.app(.small, .medium)).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(on ? .white : .ink).padding(10).frame(maxWidth: .infinity, minHeight: 106).background(on ? Color.ink : .n100, in: .rect(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(Press()).accessibilityLabel("สัดส่วน \(label)").accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// What is seen where the video does not fill the frame.
struct BackdropPanel: View {
    let model: EditorModel
    var body: some View {
        ToolPanel("พื้นหลัง", model) {
            PanelHint("เห็นเมื่อวิดีโอไม่เต็มจอ เช่น คลิปแนวนอนในจอแนวตั้ง")
            BackdropPick(model: model)
        }
    }
}

struct BackdropPick: View {
    let model: EditorModel
    private static let plain = [("blur", "เบลอจากคลิป"), ("#000000", "ดำ"), ("#ffffff", "ขาว")]

    var body: some View {
        let now = model.project.background.lowercased()
        VStack(alignment: .leading, spacing: 4) {
            ChipWrap { ForEach(Self.plain, id: \.0) { v, name in Chip(name, on: now == v) { model.commit { var p = $0; p.background = v; return p } } } }
            ColourPick("สีอื่น", now == "blur" ? "#000000" : model.project.background) { v in model.trail { var p = $0; p.background = v; return p } }
        }
    }
}
