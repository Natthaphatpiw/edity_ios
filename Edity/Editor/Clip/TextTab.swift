import SwiftUI

/// The words of a text clip and how they look.
struct TextTab: View {
    let model: EditorModel
    let clip: Clip
    @State private var accents = false
    @State private var capital = false
    @State private var lit = ""
    private var st: TextStyle { clip.style ?? TextStyle() }
    private static let letters: [(String, String)] = [("a", "àáâäãå"), ("e", "èéêë"), ("i o u", "ìíîïòóôöõùúûü"), ("อื่น ๆ", "çñßœæÿ")]

    var body: some View {
        PanelPart {
            TextField("", text: Binding { clip.text ?? "" } set: { write($0) }, axis: .vertical).lineLimit(2...5).fieldBox().accessibilityLabel("ข้อความ")
            let fix = TypedAccents.fix(clip.text ?? "")
            if !fix.pairs.isEmpty { Button("เปลี่ยน \(TypedAccents.label(fix.pairs))") { write(fix.result) }.buttonStyle(.lineSmall) }
            TextLink(accents ? "ซ่อนตัวอักษรมีเครื่องหมาย" : "ใส่ é à ç ñ") { withAnimation(.move) { accents.toggle() } }
            if accents { accentKeys }
            PanelRow("เน้นคำ") {
                TextField("", text: $lit, prompt: Text("คั่นด้วย , เช่น ติดทน, 290.-").foregroundStyle(.muted)).font(.app(.small)).padding(.horizontal, 14).frame(minWidth: 180, minHeight: Metrics.touch).background(.n100, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous)).typedBox(Metrics.tileRadius).accessibilityLabel("เน้นคำ")
                    .onAppear { lit = (clip.highlights ?? []).joined(separator: ", ") }
                    .onChange(of: lit) { _, now in
                        let words = now.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                        if words != clip.highlights ?? [] { model.trail { TimelineOps.change($0, clip.id) { $0.highlights = words } } }
                    }
            }
        }
        PanelPart("สไตล์สำเร็จรูป") {
            TextLooks(model: model, looks: EditorCatalog.texts.filter { clip.isCaption ? $0.role == "caption" : true }) { l in model.change(clip.id) { $0.style = l.style; $0.role = l.role } }
        }
        PanelPart("ตัวอักษร") {
            MenuPick("ฟอนต์", st.font, Labels.fontMeta.items.map { ($0.id, $0.label) }) { v in style { $0.font = v } }
            slider("ขนาด", st.size, 20...200, step: 1, Shown.plain) { $0.size = $1 }
            MenuPick("น้ำหนัก", Int(st.weight), weights) { v in style { $0.weight = Double(v) } }
            MenuPick("จัดวาง", st.align, [("left", "ชิดซ้าย"), ("center", "กึ่งกลาง"), ("right", "ชิดขวา")]) { v in style { $0.align = v } }
            slider("กว้างสุด", st.maxWidth, 0.3...1, Shown.percent) { $0.maxWidth = $1 }
            colour("สีตัวอักษร", st.color) { $0.color = $1 }
            colour("สีคำเน้น", st.highlightColor) { $0.highlightColor = $1 }
            PanelSwitch("ขีดเส้นใต้บรรทัดสุดท้าย", st.underline == true) { v in style { $0.underline = v ? true : nil } }
            slider("โค้ง", st.arc ?? 0, -60...60, step: 1, { abs($0) < 3 ? "ตรง" : Shown.degrees($0) }) { $0.arc = abs($1) < 3 ? nil : $1 }
        }
        PanelPart("ขอบ พื้นหลัง เงา") {
            slider("ขอบ", st.strokeWidth, 0...20, step: 0.5, { String(format: "%.1f", $0) }) { $0.strokeWidth = $1 }
            if st.strokeWidth > 0 { colour("สีขอบ", st.strokeColor) { $0.strokeColor = $1 } }
            PanelSwitch("พื้นหลัง", st.background != nil) { v in style { $0.background = v ? EditorCatalog.plate : nil } }
            if let b = st.background { colour("สีพื้น", b) { $0.background = $1 } }
            PanelSwitch("เงา", st.shadow) { v in style { $0.shadow = v } }
        }
        PlacePart(model: model, clip: clip)
        TimePart(model: model, clip: clip)
    }

    /// composed letters: "e" and an accent after it are one "é", so they measure and draw as one
    private func write(_ words: String) {
        let t = words.precomposedStringWithCanonicalMapping
        guard t != clip.text else { return }
        model.trail { TimelineOps.change($0, clip.id) { $0.text = t; $0.name = String(t.prefix(24)) } }
    }

    private func style(_ edit: (inout TextStyle) -> Void) { model.change(clip.id) { var s = $0.style ?? TextStyle(); edit(&s); $0.style = s } }

    private func slider(_ label: String, _ value: Double, _ range: ClosedRange<Double>, step: Double = 0.01, _ shown: @escaping (Double) -> String, _ write: @escaping (inout TextStyle, Double) -> Void) -> some View {
        ClipSlider(model, clip, label, value, range, step: step, shown: shown) { c, v in var s = c.style ?? TextStyle(); write(&s, v); c.style = s }
    }
    private func colour(_ label: String, _ value: String, _ write: @escaping (inout TextStyle, String) -> Void) -> some View {
        ColourPick(label, value) { v in model.trail { TimelineOps.change($0, clip.id) { var s = $0.style ?? TextStyle(); write(&s, v); $0.style = s } } }
    }

    /// the weights this face really has
    private var weights: [(Int, String)] {
        let names = [400: "ปกติ", 500: "กลาง", 600: "หนา", 700: "หนามาก", 800: "หนาสุด"], now = Int(st.weight)
        let have = VideoFonts.weights(st.font)
        return (have.contains(now) ? have : (have + [now]).sorted()).map { ($0, names[$0] ?? "\($0)") }
    }

    private var accentKeys: some View {
        VStack(alignment: .leading, spacing: 8) {
            PanelSwitch("ตัวพิมพ์ใหญ่", capital) { capital = $0 }
            ForEach(Self.letters, id: \.0) { _, chars in
                Flow(spacing: 6) {
                    ForEach(Array(chars), id: \.self) { c in
                        let ch = capital && c != "ß" ? String(c).uppercased() : String(c)
                        Button { write((clip.text ?? "") + ch) } label: { Text(ch).font(.app(.body)).foregroundStyle(.ink).frame(width: 44, height: 44).background(.white, in: .rect(cornerRadius: 10, style: .continuous)) }.buttonStyle(Press()).accessibilityLabel("ใส่ \(ch)")
                    }
                }
            }
            PanelHint("พิมพ์ e' แล้วกดปุ่มเปลี่ยนเป็น é ที่ขึ้นใต้ช่องข้อความก็ได้ หรือกดตัวอักษรบนแป้นพิมพ์อังกฤษค้างไว้")
        }
        .plate(12)
    }
}
