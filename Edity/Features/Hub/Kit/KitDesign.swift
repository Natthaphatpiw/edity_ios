import SwiftUI

/// What the public page shows and how it looks.
struct KitDesign: View {
    @Bindable var desk: KitDesk

    var body: some View {
        FormCard("สิ่งที่แสดง", sub: "ชื่อ รูป แนะนำตัว และช่องทาง มาจากโปรไฟล์ของคุณ") {
            let tagline = desk.kit?.creator.tagline ?? ""
            TextInput("ประโยคใต้ชื่อ (ไม่บังคับ)", text: $desk.draft.headline, help: tagline.isEmpty ? "บอกแบรนด์ว่าคุณทำคลิปแนวไหนให้ใครดู" : "ไม่ใส่จะใช้คำโปรยในโปรไฟล์: \(tagline)", lines: 1...3, limit: 120)
            VStack(spacing: 4) {
                SwitchRow("ผู้ติดตามและยอดดูเฉลี่ย", sub: "เมื่อโพสต์จากแพลนเนอร์มียอดดูครบ 3 คลิป ยอดดูเฉลี่ยจะคิดจากโพสต์จริงแทนตัวเลขในโปรไฟล์", on: $desk.draft.showStats)
                Hairline()
                SwitchRow("เรตการ์ด", sub: "ดึงจากบริการที่เปิดขายอยู่", on: $desk.draft.showRateCard)
                if desk.draft.showRateCard, desk.shown?.services.isEmpty == true { HStack(spacing: 12) { Text("ยังไม่มีบริการที่เปิดขาย").font(.app(.small)).foregroundStyle(.ink2); TextLink("ไปตั้งราคา") { Router.shared.go(.services) }; Spacer(minLength: 0) } }
                Hairline()
                SwitchRow("ปุ่มขอใบเสนอราคา", sub: "แบรนด์ฝากชื่อและช่องทางติดต่อไว้ แล้วขึ้นเป็นงานใหม่ในแพลนเนอร์ของคุณ", on: $desk.draft.showInquiry)
            }
        }
        FormCard("คลิปที่อยากให้เห็นก่อน", sub: "เลือกได้ \(KitDesk.mostClips) คลิป ตามลำดับที่กด ถ้าไม่เลือก จะใช้คลิปที่ยอดดูสูงสุด") {
            if desk.clips.isEmpty { HStack(spacing: 12) { Text("ยังไม่มีผลงาน").font(.app(.small)).foregroundStyle(.ink2); Button("เพิ่มผลงาน") { Router.shared.go(.portfolio) }.buttonStyle(.lineSmall) } } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3), alignment: .leading, spacing: 14) { ForEach(desk.clips, id: \.id) { clip($0) } }
            }
            Field("การวางคลิป") { Segmented([("grid", "เท่ากันทุกคลิป"), ("spotlight", "คลิปแรกใหญ่")], value: $desk.draft.layout) }
        }
        FormCard("สีของหน้า") {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) { ForEach(KitTheme.names, id: \.id) { ThemeTile(id: $0.id, name: $0.name, accent: desk.draft.accent, on: desk.draft.theme == $0.id) { id in desk.draft.theme = id } } }
            Field("สีปุ่ม") { KitAccents(accent: $desk.draft.accent) }
        }
    }

    private func clip(_ c: PortfolioItem) -> some View {
        let id = c.id ?? "", n = (desk.featured.firstIndex(of: id) ?? -1) + 1, full = n == 0 && desk.featured.count >= KitDesk.mostClips
        return Button { Haptic.pick(); desk.toggle(id) } label: {
            VStack(alignment: .leading, spacing: 6) {
                ZStack(alignment: .topLeading) {
                    ZStack { Color.n800; if c.thumb.isEmpty { Text(c.title).font(.app(.tiny)).foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(4).padding(8) } else { Picture(c.thumb) } }
                        .aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 14, style: .continuous))
                        .padding(3).overlay { if n > 0 { RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(.ink, lineWidth: 2) } }
                    if n > 0 { Text("\(n)").font(.app(.small, .semibold)).monospacedDigit().foregroundStyle(.white).frame(minWidth: 26, minHeight: 26).background(.ink, in: .circle).overlay(Circle().strokeBorder(.white, lineWidth: 2)).padding(9) }
                }
                Text(c.title).font(.app(.small)).foregroundStyle(.ink).lineLimit(2).multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(Press()).disabled(full).opacity(full ? 0.45 : 1)
        .accessibilityLabel(c.title).accessibilityValue(n > 0 ? "ลำดับที่ \(n)" : "ไม่ได้เลือก").accessibilityAddTraits(n > 0 ? .isSelected : [])
    }
}

/// the page in small: its sky, one card, a name and the button
private struct ThemeTile: View {
    let id: String, name: String, accent: String, on: Bool
    let pick: (String) -> Void
    var body: some View {
        let t = KitTheme(id, accent: accent)
        Button { Haptic.pick(); pick(id) } label: {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 9) { Capsule().fill(t.ink).frame(width: 66, height: 6); Capsule().fill(t.accent).frame(height: 15) }
                    .padding(10).background(t.fill, in: .rect(cornerRadius: 9)).overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(t.line, lineWidth: 1))
                    .padding(.horizontal, 10).padding(.top, 16).padding(.bottom, 12)
                    .background { ZStack { t.ground; LinearGradient(colors: [t.accent.opacity(0.38), t.accent.opacity(0)], startPoint: .top, endPoint: .init(x: 0.5, y: 0.75)) }.clipShape(.rect(cornerRadius: 13)) }
                    .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(t.line, lineWidth: 1))
                HStack { Text(name).font(.app(.label, .medium)).foregroundStyle(.ink); Spacer(minLength: 4); if on { Tick() } }.frame(minHeight: 22).padding(.horizontal, 4)
            }
            .padding(8).background(.white, in: .rect(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(on ? Color.ink : .n200, lineWidth: 1.5))
        }
        .buttonStyle(Press()).accessibilityLabel("พื้นหน้า \(name)").accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// the colour of the button: six that read well, or any other
private struct KitAccents: View {
    @Binding var accent: String
    private let names = ["ฟ้า", "ดำ", "เขียว", "ส้ม", "ชมพู", "ม่วง"]
    private var own: Bool { !KitTheme.accents.contains { $0.lowercased() == accent.lowercased() } }

    var body: some View {
        Flow(spacing: 8) {
            ForEach(Array(zip(KitTheme.accents, names)), id: \.0) { hex, name in
                let on = hex.lowercased() == accent.lowercased()
                Button { Haptic.pick(); accent = hex } label: { Circle().fill(KitTheme.colour(hex)).padding(5).overlay { if on { Circle().strokeBorder(.ink, lineWidth: 2) } }.frame(width: 46, height: 46) }
                    .buttonStyle(Press()).accessibilityLabel("สี\(name)").accessibilityAddTraits(on ? .isSelected : [])
            }
            ColorPicker(selection: Binding { KitTheme.colour(accent) } set: { accent = KitTheme.text($0) }, supportsOpacity: false) { Text("เลือกเอง").font(.app(.small)).foregroundStyle(.ink) }
                .padding(.horizontal, 14).frame(minHeight: 46).background(.n100, in: .capsule).overlay { if own { Capsule().strokeBorder(.ink, lineWidth: 2) } }.fixedSize()
        }
    }
}
