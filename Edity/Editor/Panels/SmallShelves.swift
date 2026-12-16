import SwiftUI

struct StickerPanel: View {
    let model: EditorModel
    var body: some View {
        ToolPanel("สติกเกอร์", model) {
            PanelHint("กดเพื่อวางที่หัวอ่าน แล้วลากย้ายในจอพรีวิว")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 56), spacing: 8)], spacing: 8) {
                ForEach(EditorCatalog.stickers, id: \.self) { e in
                    Button {
                        Haptic.pick()
                        model.addSticker(e)
                    } label: { Text(e).font(.fixed(28)).frame(maxWidth: .infinity, minHeight: 56).background(.n100, in: .rect(cornerRadius: 14, style: .continuous)) }.buttonStyle(Press())
                }
            }
        }
    }
}

struct EffectPanel: View {
    let model: EditorModel
    var body: some View {
        ToolPanel("เอฟเฟกต์", model) {
            PanelHint("วางเป็นเลเยอร์เอฟเฟกต์ที่หัวอ่าน ครอบทุกอย่างที่อยู่ข้างใต้")
            NamedTiles(items: Labels.effectLabels.items, on: nil) { model.addEffect(EffectKind(rawValue: $0)) }
        }
    }
}

struct TransitionPanel: View {
    let model: EditorModel
    var body: some View {
        ToolPanel("ทรานสิชัน", model) {
            PanelHint("ใส่ที่ต้นคลิปที่เลือก (หรือคลิปใต้หัวอ่าน)")
            NamedTiles(items: Labels.transitionLabels.items, on: model.joined.first.map { $0.transition?.type.rawValue ?? "none" }) { id in
                let done = model.apply(TransitionType(rawValue: id))
                model.say(done ? "ใส่ “\(Labels.transitionLabels[id])” แล้ว" : "เลือกคลิปวิดีโอก่อน", done ? .good : .plain)
            }
        }
    }
}

struct FilterPanel: View {
    let model: EditorModel
    @State private var samples: [CGImage] = []
    /// the picture the looks are shown on: the picked one, or the one under the playhead
    private var shown: Clip? {
        if let c = model.clip, c.isMedia { return c }
        let there = model.project.clips.filter { $0.isMedia && $0.start <= model.time && model.time < $0.end }
        return there.first { $0.trackId == model.project.main.id } ?? there.first ?? model.project.clips.first(where: \.isMedia)
    }

    var body: some View {
        let clip = shown, now = clip.map { $0.look.preset.isEmpty ? "none" : $0.look.preset }
        ToolPanel("ฟิลเตอร์", model) {
            PanelHint(!model.picked.contains(where: \.isMedia) ? "ยังไม่ได้เลือกคลิป จะใช้กับวิดีโอทั้งหมด" : "ใช้กับคลิปที่เลือก")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10, alignment: .top)], alignment: .leading, spacing: 12) {
                ForEach(Array(EditorCatalog.looks.enumerated()), id: \.element.id) { i, l in tile(l, i < samples.count ? samples[i] : nil, on: l.id == now) }
            }
        }
        .task(id: clip?.id) {
            guard let clip else { return }
            let made = await VideoExport.samples(of: clip, in: model.project, at: model.time, looks: EditorCatalog.looks.map(\.filter), size: CGSize(width: 264, height: 264))
            if !Task.isCancelled { withAnimation(.easeOut(duration: 0.2)) { samples = made } }
        }
    }

    private func tile(_ l: EditorCatalog.Look, _ sample: CGImage?, on: Bool) -> some View {
        Button {
            Haptic.pick()
            model.apply(l)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Color.n200.aspectRatio(1.15, contentMode: .fit)
                    .overlay { if let sample { Image(decorative: sample, scale: 1).resizable().scaledToFill().transition(.opacity) } }
                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                    .padding(3).overlay { RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(on ? Color.ink : .clear, lineWidth: 2) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(l.label).font(.app(.small, on ? .semibold : .medium)).foregroundStyle(.ink)
                    Text(l.desc).font(.app(.tiny)).foregroundStyle(.ink2).multilineTextAlignment(.leading)
                }
                .padding(.horizontal, 5)
            }
        }
        .buttonStyle(Press()).accessibilityElement(children: .combine).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// Names in a grid, for things a name says enough about.
struct NamedTiles: View {
    let items: [LabelMap.Item]
    let on: String?
    let pick: (String) -> Void
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], spacing: 8) {
            ForEach(items) { i in
                Button {
                    Haptic.pick()
                    pick(i.id)
                } label: { Text(i.label).font(.app(.small, .medium)).foregroundStyle(i.id == on ? .white : .ink).multilineTextAlignment(.center).padding(.horizontal, 8).frame(maxWidth: .infinity, minHeight: 52).background(i.id == on ? Color.ink : .n100, in: .rect(cornerRadius: 16, style: .continuous)) }
                    .buttonStyle(Press()).accessibilityAddTraits(i.id == on ? .isSelected : [])
            }
        }
    }
}
