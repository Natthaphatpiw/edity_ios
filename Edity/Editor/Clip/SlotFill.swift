import SwiftUI

/// On an empty place of a template: what to film there, and the way to put one's own clip in.
struct SlotFill: View {
    let model: EditorModel
    let clip: Clip
    @State private var picking = false

    var body: some View {
        if let a = model.project.asset(clip.assetId), a.isPlaceholder {
            VStack(alignment: .leading, spacing: 4) {
                Text("ช่องที่ \(Int(a.slot?.index ?? 0) + 1) เหลือช่องว่าง \(model.project.emptySlots.count) ช่อง").font(.app(.small)).foregroundStyle(.ink2)
                Text(a.slot?.label ?? "").font(.app(.lead, .semibold)).foregroundStyle(.ink)
                if let hint = a.slot?.hint, !hint.isEmpty { Text(hint).font(.app(.small)).foregroundStyle(.ink2) }
                Button("แทนที่ด้วยคลิปของฉัน") { picking = true }.buttonStyle(PillStyle(kind: .ink)).padding(.top, 8)
            }
            .plate()
            .mediaPicker($picking, kinds: [.video, .image]) { files in
                guard let f = files.first else { return }
                model.fill(clip.id, with: f)
            }
        }
    }
}

extension EditorModel {
    func fill(_ slot: String, with f: MediaFile) {
        commit { TemplateProject.fill($0, slot, with: f.asset) }
        // on to the next empty place
        if let next = project.emptySlots.first, let c = project.clips.first(where: { $0.assetId == next.id }) { select([c.id], reveal: true) } else {
            select([])
            say("ใส่คลิปครบทุกช่องแล้ว", .good)
        }
    }
}
