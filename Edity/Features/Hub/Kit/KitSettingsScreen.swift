import SwiftUI

/// Creator Hub's media kit: the link to put in a bio, how the page looks, and which brands came.
struct KitSettingsScreen: View {
    enum Part { case design, brands }
    @State private var desk = KitDesk()
    @State private var part: Part
    @State private var previewing = false

    init(part: Part = .design) { _part = State(initialValue: part) }

    var body: some View {
        Screen("มีเดียคิท", refresh: desk.dirty ? nil : { await desk.load() }) {
            Load(desk.page) { p in
                if let cr = p.profile.creator, p.kit != nil {
                    KitLinkCard(handle: cr.handle, draft: cr.status != "published")
                    Segmented([(.design, "แต่งหน้า"), (.brands, desk.fresh > 0 ? "แบรนด์ที่สนใจ (\(desk.fresh) ใหม่)" : "แบรนด์ที่สนใจ")], value: $part)
                    if part == .design { KitDesign(desk: desk) } else { KitRadar(desk: desk) }
                } else {
                    Card { EmptyNote(.user, "ต้องมีโปรไฟล์ครีเอเตอร์ก่อน", "มีเดียคิทใช้ชื่อ รูป ผลงาน และช่องทางจากโปรไฟล์ กรอกครั้งเดียวใช้ได้ทั้งสองที่", button: "ไปกรอกโปรไฟล์") { Router.shared.go(.hubProfile) } }
                }
            } skeleton: { Card { Bone(width: 120, height: 20); Bone(height: 52, radius: 14); Bone(width: 180, height: 44, radius: 22) }; Card { RowSkeleton(rows: 4) } }
        } bottom: {
            if desk.kit != nil, part == .design {
                if desk.dirty { Text("หน้าจริงยังไม่เปลี่ยนจนกว่าจะบันทึก").font(.app(.small)).foregroundStyle(.ink2) }
                Beside(spacing: 10) {
                    Button("ดูตัวอย่าง") { previewing = true }.buttonStyle(.lineLarge)
                    ActionButton("บันทึก", busy: "กำลังบันทึก", ticks: true) { try await desk.save() }.disabled(!desk.dirty)
                }
            }
        }
        .asksBeforeLeaving(desk.dirty)
        .sheet(isPresented: $previewing) { if let k = desk.shown { KitPreview(kit: k) } }
        .onPaid(.proPlan) { await desk.load() }
    }
}

/// the page itself with the choices of the form, before they are saved
private struct KitPreview: View {
    let kit: PublicMediaKit
    @Environment(\.dismiss) private var dismiss
    private var theme: KitTheme { let c = kit.creator.mediaKit ?? .standard; return KitTheme(c.theme, accent: c.accent) }

    var body: some View {
        ScrollView { KitPage(kit: kit, use: .preview).frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.vertical, 12).frame(maxWidth: .infinity) }
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack { Text("ตัวอย่าง").font(.app(.lead, .semibold)).foregroundStyle(theme.ink).accessibilityAddTraits(.isHeader); Spacer(); RoundButton("xmark", "ปิด") { dismiss() } }.padding(.horizontal, Metrics.gutter).padding(.vertical, 8)
            }
            .background { ZStack(alignment: .top) { theme.ground; LinearGradient(colors: [theme.accent.opacity(0.38), theme.accent.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 420) }.ignoresSafeArea() }
    }
}
