import SwiftUI

/// The whole project at a glance, its shape and background, and the markers on the timeline.
struct ProjectPanel: View {
    let model: EditorModel
    @State private var name = ""

    var body: some View {
        let p = model.project, s = p.aspectRatio.frame
        ToolPanel("รายละเอียดโปรเจกต์", model) {
            PanelPart("ภาพรวม") {
                TextInput("ชื่อ", text: $name, limit: 80).onAppear { name = p.name }.onSubmit { model.rename(name) }.onDisappear { if name != model.project.name { model.rename(name) } }
                Pair("ความยาว", TimeScale.clock(model.length, 2))
                Pair("ขนาดภาพ", "\(Int(s.width)) × \(Int(s.height)) พิกเซล")
                Pair("ชิ้นบนไทม์ไลน์", "\(p.clips.count) ชิ้น ใน \(p.tracks.count) แทร็ก")
            }
            PanelPart("สัดส่วนภาพ") { ShapePick(model: model) }
            PanelPart("พื้นหลัง") { BackdropPick(model: model) }
            PanelPart("หมุดบนไทม์ไลน์", action: "ปักที่หัวอ่าน", run: { model.addMarker() }) {
                let marks = (p.markers ?? []).sorted { $0.t < $1.t }
                if marks.isEmpty { PanelHint("ยังไม่มีหมุด ปักไว้ตรงจุดที่จะกลับมาแก้ เช่น จังหวะเพลงหรือคำที่ต้องใส่ข้อความ แล้วคลิปจะดูดเข้าหาหมุดตอนลาก") }
                ForEach(Array(marks.enumerated()), id: \.element.id) { i, m in MarkerRow(model: model, marker: m, number: i + 1) }
            }
        }
    }
}

private struct MarkerRow: View {
    let model: EditorModel
    let marker: Marker
    let number: Int

    var body: some View {
        HStack(spacing: 8) {
            Button {
                model.pause()
                model.seek(marker.t)
            } label: { Text(TimeScale.clock(marker.t, 2)).font(.app(.small, .medium)).monospacedDigit().foregroundStyle(.skyDeep).frame(minWidth: 64, minHeight: Metrics.touch, alignment: .leading) }
                .buttonStyle(Press()).accessibilityLabel("ไปที่หมุด \(TimeScale.clock(marker.t, 2))")
            TextField("", text: Binding { marker.label ?? "" } set: { v in edit { $0.label = v.isEmpty ? nil : String(v.prefix(40)) } }, prompt: Text("หมุด \(number)").foregroundStyle(.muted)).font(.app(.small)).padding(.horizontal, 12).frame(minHeight: Metrics.touch).background(.n100, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous)).typedBox(Metrics.tileRadius).accessibilityLabel("ชื่อหมุด \(number)")
            Button { model.commit { var p = $0; p.markers?.removeAll { $0.id == marker.id }; return p } } label: { Image(systemName: "trash").font(.fixed(15)).foregroundStyle(.bad).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลบหมุด \(number)")
        }
    }

    private func edit(_ change: @escaping (inout Marker) -> Void) {
        model.trail { p in
            var n = p
            if let i = n.markers?.firstIndex(where: { $0.id == marker.id }) { change(&n.markers![i]) }
            return n
        }
    }
}
