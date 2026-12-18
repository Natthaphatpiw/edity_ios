import SwiftUI

/// A piece being added: from a post that is already out, or a clip of the library.
struct PortfolioDraft: Identifiable {
    let id = UUID()
    var title = "", brand = "", url = "", thumb = ""
    var platform = SocialPlatform.tiktok
    var views = 0.0
    var video: CreatorVideo?
    init() {}
    init(_ v: CreatorVideo) { take(v) }

    mutating func take(_ v: CreatorVideo) { video = v; thumb = v.thumb ?? ""; if title.isEmpty { title = String(v.title.prefix(80)) } }

    var piece: PortfolioItem {
        func clean(_ s: String) -> String? { let t = s.trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? nil : t }
        // an address typed without its https:// would be dropped by the server
        let link = clean(url).map { $0.contains("://") ? $0 : "https://" + $0 }
        return PortfolioItem(title: clean(title) ?? "", platform: platform, views: views, thumb: thumb, url: link, videoUrl: video?.url, brand: clean(brand))
    }
}

struct PortfolioForm: View {
    @State var draft: PortfolioDraft
    let save: (PortfolioItem) async throws -> Void
    @State private var choosing = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Screen("เพิ่มผลงาน", closes: true) {
                Card(spacing: 14) {
                    if let v = draft.video {
                        HStack(spacing: 14) {
                            ClipCover(v).frame(width: 54, height: 96).background(.ink).clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("ใช้คลิปจากคลังวิดีโอ นายจ้างกดเล่นได้ในหน้าโปรไฟล์").font(.app(.small)).foregroundStyle(.ink2)
                                HStack(spacing: 18) { TextLink("เปลี่ยนคลิป") { choosing = true }; TextLink("ไม่ใช้คลิปนี้") { draft.video = nil; draft.thumb = "" } }
                            }
                        }
                    } else {
                        Field("ภาพปก") { PictureInput("ใส่ภาพปก", address: $draft.thumb, shape: .tall) }
                        Button("ใช้คลิปจากคลังวิดีโอแทน") { choosing = true }.buttonStyle(.line)
                    }
                }
                Card(spacing: 18) {
                    TextInput("ชื่อผลงาน", text: $draft.title, help: "สินค้าและแนวคลิป เช่น รีวิวเซรั่ม 7 วัน", limit: 80)
                    TextInput("แบรนด์ที่ทำให้", text: $draft.brand, prompt: "ไม่บังคับ", limit: 60)
                    Field("ลงที่ช่องไหน") { ChipPicks(Labels.platforms, picked: Binding { [draft.platform] } set: { if let p = $0.first { draft.platform = p } }, single: true) }
                    TextInput("ลิงก์โพสต์จริง", text: $draft.url, prompt: "https://", help: "นายจ้างกดไปดูคลิปและยอดจริงได้", limit: 300) { Check.linkProblem(draft.url) }.keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    NumberInput("ยอดดู", value: $draft.views, unit: "ครั้ง")
                }
            } bottom: {
                ActionButton("เพิ่มในโปรไฟล์", busy: "กำลังบันทึก") { try await save(draft.piece); dismiss() }.disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .inSheet().presentationDragIndicator(.visible).presentationCornerRadius(32)
        .sheet(isPresented: $choosing) { ClipPicker(title: "เลือกคลิปจากคลัง") { draft.take($0); choosing = false } }
    }
}
