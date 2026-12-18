import SwiftUI

/// The picture that is looked at, what can be done with it, and all the others.
struct ImageShelfPart: View {
    @Bindable var desk: ImageDesk
    /// at most so many go into a clip
    let room: Int
    let use: () -> Void
    @State private var sharing: ShareThing?
    @State private var told = false
    @State private var dropping = false

    var body: some View {
        Card(spacing: 16) {
            if let i = desk.image {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ภาพของคุณ \(Text("\(desk.all.count)").foregroundStyle(.ink2))").font(.app(.heading, .semibold)).monospacedDigit().foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    Text(facts(i)).font(.app(.small)).foregroundStyle(.ink2)
                }
                LocalPicture(i.url, side: 1200, fit: .fit)
                    .aspectRatio(max(0.5, i.height > 0 ? i.width / i.height : 1), contentMode: .fit).frame(maxHeight: 420).frame(maxWidth: .infinity).padding(12)
                    .background { if i.transparent { Squares() } else { Color.n100 } }
                    .clipShape(.rect(cornerRadius: 20, style: .continuous))
                    .accessibilityLabel(i.prompt).accessibilityAddTraits(.isImage)
                words(i)
                buttons(i)
                if desk.all.count > 1 { others(i) }
                if desk.all.contains(where: { $0.maker == "library" && desk.picked.contains($0.id) }) || i.maker == "library" { credits(i) }
                VStack(alignment: .leading, spacing: 12) {
                    Text("เลือกไว้ \(min(room, max(1, desk.picked.count))) รูป ส่งไปใช้ในคลิปได้ครั้งละไม่เกิน \(room) รูป").font(.app(.small)).foregroundStyle(.ink)
                    Button(action: use) { Text(room < 6 || desk.picked.count < 2 ? "ใช้รูปนี้ในคลิป" : "นำไปตัดคลิป") }.buttonStyle(.line).environment(\.inCard, false)
                }
                .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
            } else {
                EmptyNote(.image, "ยังไม่มีภาพ", "พิมพ์บอกภาพที่อยากได้แล้วกดวาดภาพ หรือเลือกรูปสินค้ามาแต่ง ภาพที่ได้จะเก็บไว้ในเครื่องนี้ กลับมาเปิดใหม่ก็ยังอยู่")
            }
        }
        .shares($sharing)
        .onChange(of: desk.shown) { told = false }
        .confirmationDialog("ลบภาพนี้ออกจากเครื่องไหม", isPresented: $dropping, titleVisibility: .visible) { Button("ลบภาพนี้", role: .destructive) { if let i = desk.image { withAnimation(.move) { desk.remove(i) } } }; Button("เก็บไว้", role: .cancel) {} }
    }

    private func facts(_ i: ShelfImage) -> String {
        i.maker == "upload" ? "รูปที่เลือกจากเครื่อง" : i.maker == "library" ? "จากคลังภาพฟรี" : "\(Labels.imageStudioStyles[i.style]) สัดส่วน \(i.aspect) จาก \(ImageWords.makers[i.maker] ?? "")"
    }

    private func words(_ i: ShelfImage) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text((i.editedFrom != nil ? "แก้ตามคำสั่ง: " : i.maker == "upload" ? "ไฟล์: " : i.maker == "library" ? "คำค้น: " : "คำสั่ง: ") + i.prompt).font(.app(.small)).foregroundStyle(.ink2).lineLimit(told ? nil : 2)
            if let e = i.enhanced, e != i.prompt, i.editedFrom == nil {
                DisclosureGroup(isExpanded: $told) { Text(e).font(.app(.small)).foregroundStyle(.ink2).textSelection(.enabled).plate() } label: { Text("ดูคำที่ส่งให้ AI วาดจริง").font(.app(.small, .medium)).foregroundStyle(.ink).frame(minHeight: Metrics.touch) }.tint(.ink2)
            }
        }
    }

    private func buttons(_ i: ShelfImage) -> some View {
        ChipWrap {
            Button("บันทึกลงรูปภาพ") { Task { do { try await ClipLibrary.toPhotos(i.url); Toast.show("บันทึกลงรูปภาพแล้ว") } catch { Problem.show(error) } } }.buttonStyle(.line)
            if desk.job != .edit { Button("แก้ภาพนี้") { withAnimation(.move) { desk.job = .edit } }.buttonStyle(.line) }
            if i.drawn, i.editedFrom == nil { Button("ใช้คำสั่งนี้อีกครั้ง") { withAnimation(.move) { desk.reuse(i) } }.buttonStyle(.line) }
            Button("แชร์") { sharing = ShareThing(i.url) }.buttonStyle(.line)
            Button("ลบภาพนี้") { dropping = true }.buttonStyle(.danger)
        }
    }

    private func others(_ now: ShelfImage) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Hairline()
            Text("แตะภาพเพื่อดู ติ๊กมุมขวาบนเพื่อเลือกส่งไปตัดคลิปพร้อมกัน").font(.app(.small)).foregroundStyle(.ink2)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(desk.all) { g in
                    let on = desk.picked.contains(g.id)
                    Button { Haptic.pick(); withAnimation(.easeOut(duration: 0.18)) { desk.shown = g.id } } label: {
                        LocalPicture(g.url, side: 360).aspectRatio(1, contentMode: .fit).background(.n100).clipShape(.rect(cornerRadius: 16, style: .continuous))
                            .overlay { if g.id == now.id { RoundedRectangle(cornerRadius: 19, style: .continuous).strokeBorder(.ink, lineWidth: 2).padding(-4) } }
                    }
                    .buttonStyle(Press()).accessibilityLabel("ดูภาพ \(g.prompt)").accessibilityAddTraits(g.id == now.id ? .isSelected : [])
                    .overlay(alignment: .topTrailing) {
                        Button { Haptic.pick(); desk.flip(g.id) } label: { Group { if on { Tick() } else { Circle().fill(.white).frame(width: 22, height: 22).overlay { Circle().strokeBorder(.n300, lineWidth: 1.5) } } }.frame(width: 44, height: 44).contentShape(.rect) }
                            .buttonStyle(Press()).accessibilityLabel(on ? "เอาออกจากการส่งไปตัดคลิป" : "เลือกส่งไปตัดคลิป").accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
        }
    }

    /// a found picture is free as long as its maker is named
    private func credits(_ now: ShelfImage) -> some View {
        let lines = Array(Set(desk.all.filter { $0.maker == "library" && (desk.picked.contains($0.id) || $0.id == now.id) }.compactMap { $0.credit?.line })).sorted()
        return VStack(alignment: .leading, spacing: 8) {
            Text("เครดิตภาพจากคลัง").font(.app(.body, .medium)).foregroundStyle(.ink)
            Text("วางไว้ใต้โพสต์ ตามเงื่อนไขของผู้ถ่ายภาพ").font(.app(.small)).foregroundStyle(.ink2)
            ForEach(lines, id: \.self) { Text($0).font(.app(.small)).foregroundStyle(.n700) }
            Button("คัดลอก") { copy(lines.joined(separator: "\n"), "คัดลอกแล้ว") }.buttonStyle(.lineSmall)
        }
        .plate()
    }
}

/// what stands behind a picture without a background
private struct Squares: View {
    var body: some View {
        Canvas { c, s in
            c.fill(Path(CGRect(origin: .zero, size: s)), with: .color(.white))
            let d: CGFloat = 9
            for y in 0...Int(s.height / d) { for x in 0...Int(s.width / d) where (x + y) % 2 == 0 { c.fill(Path(CGRect(x: CGFloat(x) * d, y: CGFloat(y) * d, width: d, height: d)), with: .color(.n100)) } }
        }
        .accessibilityHidden(true)
    }
}
