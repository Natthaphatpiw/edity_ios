import SwiftUI

/// the clips to cut, in their order
struct ClipsPart: View {
    /// opens the picker by itself when the studio's button was pressed without a clip; the box on the home screen does not
    var answers = true
    @State private var desk = CutDesk.shared
    @State private var pick = FilePick()
    private var files: [MediaFile] { desk.order.clips }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Group {
                if files.isEmpty {
                    DropBox(title: "คลิปของคุณ", text: "คลิปที่ต้องการตัดต่อ ใส่ได้สูงสุด \(CutOrder.maxClips) คลิป", bad: desk.nudge == .clips, pick: $pick)
                } else {
                    Text("คลิปของคุณ").font(.app(.body, .medium)).foregroundStyle(.ink)
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 10) {
                            ForEach(Array(files.enumerated()), id: \.element.id) { i, f in DeskClip(file: f, number: files.count > 1 ? i + 1 : nil) { withAnimation(.move) { desk.remove(clip: f) } } }
                            if files.count < CutOrder.maxClips { AddTile(title: "เพิ่มคลิป", width: 96, height: 170) { pick.photos = true } }
                        }
                        .padding(.horizontal, Metrics.gutter)
                    }
                    .scrollIndicators(.hidden).padding(.horizontal, -Metrics.gutter)
                }
            }
        }
        .picksMedia($pick, kinds: [.video], limit: CutOrder.maxClips - files.count) { f in withAnimation(.move) { desk.add(clips: f) } }
        .onChange(of: desk.asks) { if answers, desk.nudge == .clips { pick.photos = true } }
    }
}

/// the clip (or the saved style) to follow
struct ReferencePart: View {
    @State private var desk = CutDesk.shared
    @State private var pick = FilePick()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !desk.styles.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("สไตล์ที่ Edity จำไว้").font(.app(.small, .medium)).foregroundStyle(.ink)
                    ChipRow { ForEach(desk.styles) { s in Chip(s.name, on: desk.order.style?.id == s.id) { withAnimation(.move) { desk.set(style: desk.order.style?.id == s.id ? nil : s) } } } }
                }
            }
            if let s = desk.order.style {
                VStack(alignment: .leading, spacing: 4) {
                    Text("สไตล์ที่บันทึกไว้").font(.app(.small)).foregroundStyle(.n300)
                    Text(s.name).font(.app(.heading, .semibold)).foregroundStyle(.white)
                    Button("เอาออก") { withAnimation(.move) { desk.set(style: nil) } }.buttonStyle(.lineSmall).fixedSize().padding(.top, 8)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).background(.ink, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
                notes("Edity จำไว้ว่าคุณตัดแบบนี้", Array(s.dna.highlights.prefix(5)))
            } else if let f = desk.order.reference {
                HStack(spacing: 14) {
                    FileFrame(file: f).frame(width: 96, height: 170).clipShape(.rect(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 4) {
                        Tag("ใส่แล้ว", .sky)
                        Text("คลิปต้นแบบ").font(.app(.body, .medium)).foregroundStyle(.ink)
                        Text(f.name).font(.app(.small)).foregroundStyle(.ink2).lineLimit(1)
                        HStack(spacing: 8) {
                            Button("เปลี่ยนคลิป") { pick.photos = true }.buttonStyle(.lineSmall)
                            Button("เอาออก") { withAnimation(.move) { desk.set(reference: nil) } }.buttonStyle(QuietButton())
                        }
                        .environment(\.inCard, false).padding(.top, 6)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(12).background(.n100, in: .rect(cornerRadius: 22, style: .continuous))
                VStack(alignment: .leading, spacing: 8) {
                    Text("Edity จะอ่านจากคลิปของคุณ").font(.app(.small, .medium)).foregroundStyle(.ink)
                    Points(["เฮดไลน์และซับวางตรงไหน", "ฟอนต์ สี และตัวหนังสือขยับยังไง", "จังหวะตัด ช็อตยาวแค่ไหน", "ภาพประกอบ เพลง เสียงป๊อป"], step: .small)
                }
            } else {
                DropBox(title: "คลิปต้นแบบ", text: "คลิปตัวอย่างที่อยากให้ทำตาม 1 คลิป", bad: desk.nudge == .reference, pick: $pick)
                SampleReading()
            }
        }
        .picksMedia($pick, kinds: [.video], limit: 1) { f in withAnimation(.move) { desk.set(reference: f.first { $0.kind == .video }) } }
        .onChange(of: desk.asks) { if desk.nudge == .reference { pick.photos = true } }
    }

    private func notes(_ title: String, _ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(title).font(.app(.small, .medium)).foregroundStyle(.ink); ForEach(lines, id: \.self) { Note($0) } }
    }
}

/// What Edity reads from a reference, shown on a sample. A press on a line shows where it is on the picture.
private struct SampleReading: View {
    @State private var at: Int?
    private static let traits: [(String, CGRect?)] = [
        ("เฮดไลน์ขาวบนสุด ตัวเลขสำคัญเป็นสีเหลือง", CGRect(x: 0.18, y: 0.105, width: 0.64, height: 0.07)),
        ("ซับคำสั้น ๆ ขาวขอบดำ วางกลางค่อนล่าง", CGRect(x: 0.36, y: 0.695, width: 0.28, height: 0.07)),
        ("โลโก้เล็กมุมขวาบนตลอดคลิป", CGRect(x: 0.7, y: 0.035, width: 0.27, height: 0.055)),
        ("ตัดเงียบทิ้งหมด ช็อตละราว 2 วิ", nil),
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) { Text("Edity อ่านจากคลิปต้นแบบนี้ได้ว่า").font(.app(.small, .medium)).foregroundStyle(.ink); SampleTag() }
            HStack(alignment: .top, spacing: 12) {
                Picture("/brand/tpl/full.jpg").frame(width: 104, height: 185)
                    .overlay {
                        if let at, let r = Self.traits[at].1 {
                            GeometryReader { g in
                                let box = CGRect(x: r.minX * g.size.width, y: r.minY * g.size.height, width: r.width * g.size.width, height: r.height * g.size.height).insetBy(dx: -3, dy: -3)
                                Path { p in p.addRect(CGRect(origin: .zero, size: g.size)); p.addRoundedRect(in: box, cornerSize: .init(width: 4, height: 4)) }.fill(.ink.opacity(0.5), style: FillStyle(eoFill: true))
                                RoundedRectangle(cornerRadius: 4).strokeBorder(.white, lineWidth: 2).frame(width: box.width, height: box.height).offset(x: box.minX, y: box.minY)
                            }
                            .transition(.opacity)
                        }
                    }
                    .clipShape(.rect(cornerRadius: 14, style: .continuous)).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(Self.traits.enumerated()), id: \.offset) { i, t in
                        Button { withAnimation(.easeOut(duration: 0.18)) { at = at == i ? nil : i } } label: {
                            Text(t.0).font(.app(.small)).foregroundStyle(.ink).multilineTextAlignment(.leading).frame(maxWidth: .infinity, minHeight: 26, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 9)
                                .background(.noteSky, in: .rect(cornerRadius: 14, style: .continuous))
                                .overlay { if at == i, t.1 != nil { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.ink, lineWidth: 1.5) } }
                        }
                        .buttonStyle(Press())
                    }
                }
            }
        }
    }
}

// MARK: pieces

/// Photos on a press; the Files app from the small link beside it.
struct FilePick { var photos = false, files = false }
extension View {
    func picksMedia(_ p: Binding<FilePick>, kinds: Set<MediaFile.Kind>, limit: Int, done: @escaping @MainActor ([MediaFile]) -> Void) -> some View {
        mediaPicker(p.photos, kinds: kinds, limit: max(1, limit), done: done)
            // a view of its own: two importers on one view answer for each other
            .background { Color.clear.mediaPicker(p.files, kinds: kinds, limit: max(1, limit), fromFiles: true, done: done) }
    }
}

/// An empty place for a file: what goes here, and the two ways to fill it.
struct DropBox: View {
    let title: String, text: String
    var icon = "plus"
    var types = "MP4, MOV หรือ M4V"
    var bad = false
    @Binding var pick: FilePick
    var body: some View {
        VStack(spacing: 4) {
            Button { pick.photos = true } label: {
                HStack(spacing: 14) {
                    Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundStyle(.white).frame(width: 52, height: 52).background(.ink, in: .circle)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                        Text(text).font(.app(.small)).foregroundStyle(.ink2)
                        if !types.isEmpty { Text(types).font(.app(.tiny)).foregroundStyle(.muted) }
                    }
                    .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(Press())
            TextLink("เลือกจากแอปไฟล์") { pick.files = true }.frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 66)
        }
        .padding(16)
        .background(bad ? Color.badTint : .n50, in: .rect(cornerRadius: 22, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(bad ? Color.bad : .n300, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }
        .animation(.easeOut(duration: 0.18), value: bad)
    }
}

/// the first moments of a file as a still
struct FileFrame: View {
    let file: MediaFile
    var fit = false
    @State private var image: UIImage?
    var body: some View {
        Color(.n200).overlay { if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: fit ? .fit : .fill) } }.clipped()
            .task(id: file.id) { image = await file.frame(at: 0.5, side: 480) }
            .accessibilityHidden(true)
    }
}

private struct DeskClip: View {
    let file: MediaFile
    let number: Int?
    let remove: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            FileFrame(file: file).frame(width: 96, height: 170).clipShape(.rect(cornerRadius: 14, style: .continuous))
                .overlay(alignment: .topLeading) { if let number { Text("\(number)").font(.app(.tiny, .semibold)).foregroundStyle(.ink).frame(minWidth: 24, minHeight: 24).background(.white, in: .circle).padding(7) } }
                .overlay(alignment: .topTrailing) { RemoveMark(label: "เอาคลิป \(file.name) ออก", action: remove) }
                .overlay(alignment: .bottomTrailing) { Text(Fmt.clock(file.duration)).font(.app(.tiny, .medium)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 7).padding(.vertical, 2).background(.ink.opacity(0.7), in: .capsule).padding(7) }
            Text(file.name).font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(1).frame(width: 96, alignment: .leading)
        }
        .accessibilityElement(children: .contain)
    }
}

/// a small cross on a picture, with a full touch target
struct RemoveMark: View {
    let label: String
    let action: () -> Void
    var body: some View { Button(action: action) { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white).frame(width: 26, height: 26).background(.ink.opacity(0.72), in: .circle).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel(label) }
}

struct AddTile: View {
    let title: String
    let width: CGFloat, height: CGFloat
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) { Image(systemName: "plus").font(.system(size: 20, weight: .semibold)); Text(title).font(.app(.small, .medium)) }
                .foregroundStyle(.ink).frame(width: width, height: height).background(.n50, in: .rect(cornerRadius: 14, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.n300, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])) }
        }
        .buttonStyle(Press())
    }
}
