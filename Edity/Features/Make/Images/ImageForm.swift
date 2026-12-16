import SwiftUI

/// What picture: drawn from words, changed from one that is here, or found in the free library.
struct ImageForm: View {
    @Bindable var desk: ImageDesk
    @State private var bringing = false

    var body: some View {
        Card(spacing: 20) {
            Segmented([(ImageDesk.Job.draw, "วาดใหม่"), (.edit, "แก้ภาพ"), (.find, "คลังภาพฟรี")], value: $desk.job)
            switch desk.job {
            case .draw: draw; maker
            case .edit: edit; if desk.image != nil { maker }
            case .find: find
            }
        }
        .mediaPicker($bringing, kinds: [.image]) { f in if let one = f.first { Task { await desk.bring(one) } } }
        .onChange(of: desk.job) { desk.problem = nil }
    }

    // MARK: drawing

    @ViewBuilder private var draw: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextInput("อธิบายภาพที่อยากได้ (ไทยหรืออังกฤษ)", text: $desk.prompt, prompt: "เช่น หยดเซรั่มใสบนกระจก แสงเช้านุ่ม หรือ ผลราสป์เบอร์รีสดกับดอกกุหลาบชมพู", lines: 3...8, limit: 400)
            ChipWrap { ForEach(ImageWords.starters) { s in Chip(s.label, on: false) { desk.prompt = s.prompt; desk.style = s.style; desk.aspect = s.aspect; desk.problem = nil } } }
        }
        Field("สไตล์ภาพ") { VStack(spacing: 10) { ForEach(Labels.imageStudioStyles.items) { k in OptionBox(title: k.label, text: Labels.imageStudioStylesDesc[k.id], on: desk.style == k.id) { desk.style = k.id } } } }
        Field("สัดส่วนภาพ") {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) { ForEach(ImageWords.aspects, id: \.0) { key, name, hint in ShapeBox(aspect: key, name: name, hint: hint, on: desk.aspect == key) { desk.aspect = key } } }
        }
    }

    // MARK: changing

    @ViewBuilder private var edit: some View {
        if let i = desk.image {
            HStack(spacing: 12) {
                LocalPicture(i.url, side: 160).frame(width: 60, height: 60).background(.n100).clipShape(.rect(cornerRadius: 14, style: .continuous))
                Text("แก้จากภาพนี้ ภาพเดิมยังอยู่ และจะได้ภาพใหม่เพิ่มอีกหนึ่งภาพ").font(.app(.small)).foregroundStyle(.ink2)
            }
            Button("ใช้รูปจากเครื่อง") { bringing = true }.buttonStyle(.line).frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 10) {
                TextInput("อยากแก้ตรงไหน", text: $desk.change, prompt: "เช่น เปลี่ยนพื้นหลังเป็นสีชมพูอ่อน หรือ ลบโลโก้มุมขวาออก", lines: 2...6, limit: 300)
                ForEach(ImageWords.edits, id: \.self) { e in
                    Button { Haptic.pick(); desk.change = e; desk.problem = nil } label: { Text(e).font(.app(.small)).foregroundStyle(.n700).multilineTextAlignment(.leading).padding(.horizontal, 16).padding(.vertical, 10).frame(maxWidth: .infinity, minHeight: Metrics.touch, alignment: .leading).background(.n100, in: .rect(cornerRadius: 16, style: .continuous)) }.buttonStyle(Press())
                }
            }
        } else {
            EmptyNote(.image, "เลือกรูปที่จะแก้", "รูปสินค้าหรือรูปที่ถ่ายไว้ ตัดพื้นหลัง เปลี่ยนฉาก หรือปรับแสงได้", button: "เลือกรูปจากเครื่อง") { bringing = true }
        }
    }

    private var maker: some View {
        Field("ใช้ AI ตัวไหน") {
            VStack(spacing: 10) {
                ForEach([("gemini", "Gemini", "เร็ว สมจริง ทำพื้นหลังโปร่งได้"), ("openai", "OpenAI", "รายละเอียดแน่น คุมองค์ประกอบได้ดี")], id: \.0) { id, name, text in
                    let off = AI.shared.status != nil && (id == "gemini" ? desk.can?.gemini : desk.can?.openai) != true
                    OptionBox(title: name, text: off ? "ยังไม่ได้ตั้งค่าบนเซิร์ฟเวอร์" : text, on: desk.maker == id && !off) { desk.maker = id }.disabled(off).opacity(off ? 0.55 : 1)
                }
            }
        }
    }

    // MARK: finding

    @ViewBuilder private var find: some View {
        TextInput("อยากได้ภาพอะไร", text: $desk.search, prompt: "เช่น ขวดน้ำหอมสีชมพู, ดอกกุหลาบ", help: "ภาพถ่ายและภาพวาดที่ใช้ได้ฟรี ไม่ใช้โควตา ภาพจากคลังต้องใส่เครดิตใต้โพสต์", lines: 1...4, limit: 200)
        Field("แนวภาพ") { ChipWrap { ForEach(["realistic", "cartoon"], id: \.self) { l in Chip(Labels.lookNames[l], on: desk.look == l) { desk.look = l } } } }
    }
}

/// a ratio, drawn to scale
private struct ShapeBox: View {
    let aspect: String, name: String, hint: String
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button { Haptic.pick(); action() } label: {
            VStack(spacing: 2) {
                let r = ImageWords.ratio(aspect), tall: CGFloat = aspect == "1:1" ? 32 : r > 1 ? 30 : 40
                RoundedRectangle(cornerRadius: 5, style: .continuous).fill(on ? Color.ink : .n300).frame(width: tall * r, height: tall).frame(height: 44).padding(.bottom, 4)
                Text(name).font(.app(.small, .medium)).foregroundStyle(.ink)
                Text(hint).font(.app(.tiny)).foregroundStyle(.ink2)
            }
            .multilineTextAlignment(.center).padding(.horizontal, 8).padding(.vertical, 14).frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.white, in: .rect(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Color.ink : .n200, lineWidth: 1.5) }
        }
        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// a picture file of this phone, no larger than it is shown
struct LocalPicture: View {
    let url: URL
    let side: CGFloat
    var fit = ContentMode.fill
    @State private var image: UIImage?
    init(_ url: URL, side: CGFloat, fit: ContentMode = .fill) { self.url = url; self.side = side; self.fit = fit }
    var body: some View {
        Color.clear.overlay { if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: fit) } }.clipped()
            .task(id: url) { image = await MediaFile(id: url.lastPathComponent, url: url, kind: .image, name: "").frame(at: 0, side: side) }
    }
}
