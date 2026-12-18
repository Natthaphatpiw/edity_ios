import SwiftUI

/// Puts one of the person's own styles up for others, or changes one that is up.
struct PackForm: View {
    let pack: StylePack?
    let saved: () async -> Void
    @State private var styles = Loader<CreatorMemory> { try await API.get("/v1/me/memory") }
    @State private var clips = Pages<Paged<CreatorVideo>>("/v1/hub/videos")
    @State private var style = ""
    @State private var title: String
    @State private var about: String
    @State private var price: Double
    @State private var after: String
    @State private var before: String
    @State private var live: Bool
    @State private var leaving = false
    @State private var config = AppConfig.shared
    @Environment(\.dismiss) private var dismiss

    init(pack: StylePack?, saved: @escaping () async -> Void) {
        self.pack = pack; self.saved = saved
        _title = State(initialValue: pack?.title ?? ""); _about = State(initialValue: pack?.description ?? ""); _price = State(initialValue: pack?.price ?? 0)
        _after = State(initialValue: pack?.sampleAfter ?? ""); _before = State(initialValue: pack?.sampleBefore ?? ""); _live = State(initialValue: pack.map { $0.status == "published" } ?? true)
    }

    private var badPrice: Bool { price > 0 && !StyleShelf.price.contains(price) }
    private var ready: Bool { (pack != nil || !style.isEmpty) && title.trimmingCharacters(in: .whitespacesAndNewlines).count >= 3 && !badPrice && (price == 0 || !after.isEmpty) }
    private var changed: Bool { pack.map { $0.title != title || $0.description != about || $0.price != price || ($0.sampleAfter ?? "") != after || ($0.sampleBefore ?? "") != before } ?? (!style.isEmpty || !title.isEmpty || !about.isEmpty) }

    var body: some View {
        Screen(pack != nil ? "แก้ไขสไตล์ที่แบ่งปัน" : config.digitalSales ? "แบ่งปันหรือขายสไตล์" : "แบ่งปันสไตล์", closes: true) {
            if pack == nil { Card { whichStyle } }
            Card(spacing: 18) {
                TextInput("ชื่อ", text: $title, prompt: "เช่น รีวิวน้ำหอม ตัดช้า โทนอุ่น", limit: 60)
                TextInput("คลิปที่ได้เป็นแบบไหน (ไม่บังคับ)", text: $about, lines: 2...6, limit: 400)
                if config.digitalSales {
                    let low = Int(StyleShelf.price.lowerBound), high = Int(StyleShelf.price.upperBound)
                    NumberInput("ราคา", value: $price, unit: "บาท", help: badPrice ? nil : "0 คือแจกฟรี หรือ \(low) ถึง \(high) บาท คุณได้รับ \(StyleShelf.share)%")
                    if badPrice { Note("ราคาต้องเป็น 0 หรือ \(low) ถึง \(high) บาท", .bad) }
                }
            }
            Card(spacing: 18) {
                ClipStrip(title: "คลิปตัวอย่างที่ตัดด้วยสไตล์นี้", help: price > 0 ? "จำเป็นเมื่อตั้งราคา คนซื้อดูจากคลิปนี้" : nil, clips: clips, value: $after)
                if !after.isEmpty { ClipStrip(title: "คลิปก่อนตัด", help: "ไม่บังคับ ใส่แล้วคนเห็นความต่างชัดขึ้น", clips: clips, value: $before) }
            }
            if let pack {
                Card { SwitchRow("แสดงให้คนอื่นเห็น", on: $live) }
                Button(pack.sales > 0 ? "หยุดแจกหรือขาย" : "ลบ") { leaving = true }.buttonStyle(.deleteLarge)
            }
        } bottom: {
            ActionButton(pack != nil ? "บันทึก" : "เผยแพร่", busy: "กำลังบันทึก", style: .inkLarge) { try await send() }.disabled(!ready)
        }
        .asksBeforeLeaving(changed)
        .task {
            if pack == nil { await styles.load() }
            await clips.load()
        }
        .confirmationDialog(pack.map { $0.sales > 0 ? "หยุดแจกหรือขาย \($0.title)?" : "ลบ \($0.title)?" } ?? "", isPresented: $leaving, titleVisibility: .visible) {
            Button(pack.map { $0.sales > 0 } == true ? "หยุดแจกหรือขาย" : "ลบ", role: .destructive) { Task { await remove() } }
            Button("ไม่ใช่ตอนนี้", role: .cancel) {}
        } message: { if pack.map({ $0.sales > 0 }) == true { Text("คนที่มีสไตล์นี้แล้วยังใช้ต่อได้") } }
    }

    @ViewBuilder private var whichStyle: some View {
        // a style that came from someone else is not theirs to pass on
        let own = (styles.value?.styles ?? []).filter { ($0.packId ?? "").isEmpty }
        Text("สไตล์ไหน").font(.app(.label, .medium)).foregroundStyle(.ink)
        if styles.value == nil { if case .failed(let t) = styles.phase { Trouble(text: t) { Task { await styles.load() } } } else { Bone(height: 44, radius: 22) } }
        else if own.isEmpty {
            Text("ยังไม่มีสไตล์ของตัวเอง").font(.app(.small)).foregroundStyle(.ink2)
            TextLink("ให้ Edity เรียนจากคลิปของคุณก่อน") { dismiss(); Task { try? await Task.sleep(for: .milliseconds(400)); Router.shared.openStudio(StudioStart(mode: .reference)) } }
        } else {
            ChipWrap {
                ForEach(own) { s in
                    Chip(s.name, on: style == s.id) { style = s.id; if title.isEmpty { title = String(s.name.prefix(60)) }; if about.isEmpty { about = String(s.dna.summary.prefix(400)) } }
                }
            }
        }
    }

    private func send() async throws {
        var body: JSONObject = ["title": .string(title.trimmingCharacters(in: .whitespacesAndNewlines)), "description": .string(about.trimmingCharacters(in: .whitespacesAndNewlines)), "price": .number(price), "sampleAfter": .string(after), "sampleBefore": .string(after.isEmpty ? "" : before), "publish": .bool(live)]
        if pack == nil { body["styleProfileId"] = .string(style) }
        do { try await API.tell(pack == nil ? "POST" : "PATCH", "/v1/style-packs\(pack.map { "/\($0.id)" } ?? "")", JSONValue.object(body)) }
        // taken down while this was open: the list under it says so
        catch { if error.api?.code == "removed" { await saved() }; throw error }
        Haptic.done()
        Toast.show(pack == nil ? "เผยแพร่แล้ว" : "บันทึกแล้ว")
        await saved()
        dismiss()
    }
    private func remove() async {
        guard let pack else { return }
        do { try await API.tell("DELETE", "/v1/style-packs/\(pack.id)"); Toast.show(pack.sales > 0 ? "หยุดแจกหรือขายแล้ว" : "ลบแล้ว"); await saved(); dismiss() } catch { Problem.show(error) }
    }
}

/// clips of the video library in a row, one of them picked
private struct ClipStrip: View {
    let title: String
    let help: String?
    let clips: Pages<Paged<CreatorVideo>>
    @Binding var value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) { Text(title).font(.app(.label, .medium)).foregroundStyle(.ink); if let help { Text(help).font(.app(.small)).foregroundStyle(.ink2) } }
            if clips.value != nil {
                // the one that was picked earlier can be further down the library than what is loaded
                let far = value.isEmpty || clips.items.contains { $0.url == value } ? [] : [CreatorVideo(id: "sample:\(value)", title: "คลิปที่เลือกไว้", url: value)]
                if clips.items.isEmpty, far.isEmpty { Text("ยังไม่มีคลิปในคลังวิดีโอ").font(.app(.small)).foregroundStyle(.ink2) } else {
                    ScrollView(.horizontal) {
                        LazyHStack(spacing: 10) {
                            ForEach(far + clips.items) { v in
                                let on = value == v.url
                                Button { Haptic.pick(); value = on ? "" : v.url } label: {
                                    ClipCover(v).frame(width: 76, height: 135).background(.ink).clipShape(.rect(cornerRadius: 14, style: .continuous)).overlay { if on { RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(.ink, lineWidth: 2).padding(-4) } }.overlay(alignment: .topTrailing) { if on { Tick().padding(6) } }
                                }
                                .buttonStyle(Press()).accessibilityLabel(v.title).accessibilityAddTraits(on ? .isSelected : [])
                            }
                            MoreRows(clips, across: true)
                        }
                        .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 5)
                    }
                    .scrollIndicators(.hidden).padding(.horizontal, -Metrics.cardPadding)
                }
            } else if case .failed(let t) = clips.phase { Trouble(text: t) { Task { await clips.load() } } }
            else { HStack(spacing: 10) { ForEach(0..<4, id: \.self) { _ in Bone(height: 135, radius: 14).frame(width: 76) } } }
        }
    }
}
