import SwiftUI

typealias Leave = (@escaping @MainActor () -> Void) -> Void

/// The form in a sheet over the planner.
struct PlannerEditorSheet: View {
    let id: String
    let leave: Leave
    var body: some View {
        NavigationStack { PlannerKept(id: id, closes: true, leave: leave) }.overlay(alignment: .top) { ToastView() }
    }
}

/// The address of one item (`/hub/planner?item=…`): reminders open it here.
struct PlannerItemScreen: View {
    let id: String
    @State private var store = PlannerStore.shared
    var body: some View {
        Group {
            if store.item(id) != nil { PlannerKept(id: id, closes: false) { after in Task { try? await Task.sleep(for: .milliseconds(450)); after() } } } else {
                Screen("แพลนเนอร์") {
                    Load(store.loader) { _ in Card { EmptyNote(.calendar, "ไม่พบรายการนี้แล้ว", "อาจถูกลบไปแล้ว", button: "เปิดแพลนเนอร์") { Router.shared.back(); Router.shared.go(.planner) } } }
                }
            }
        }
        .onAppear { store.claim() }
    }
}

/// An item that exists: it saves itself as it is changed, and says so.
private struct PlannerKept: View {
    let id: String
    let closes: Bool
    let leave: Leave
    @State private var draft: PlannerDraft?
    @State private var store = PlannerStore.shared
    @State private var deleting = false
    @State private var writing = false
    @Environment(\.dismiss) private var dismiss

    private var said: String { switch draft?.saving { case .busy: "กำลังบันทึก"; case .saved: "บันทึกแล้ว"; case .failed: "บันทึกไม่สำเร็จ"; default: "แก้แล้วบันทึกให้เอง" } }

    var body: some View {
        let item = store.item(id)
        Screen(draft.map { Labels.plannerKind[$0.f.kind] } ?? "แพลนเนอร์", sub: said, closes: closes) {
            if let draft, let item {
                if case .failed(let why) = draft.saving {
                    Card { Note("ที่แก้ล่าสุดยังไม่ได้บันทึก (\(why))", .bad); Button("ลองบันทึกอีกครั้ง") { draft.retry() }.buttonStyle(.line) }
                }
                if draft.work { scriptCard(item, draft) }
                PlannerFields(draft: draft, item: item)
                Button("ลบรายการนี้") { deleting = true }.buttonStyle(.danger).frame(maxWidth: .infinity).padding(.top, 6)
            } else if draft != nil { Card { EmptyNote(.calendar, "ไม่พบรายการนี้แล้ว", "อาจถูกลบไปแล้ว") } }
        }
        .environment(\.onClose, nil)
        .onAppear { if let draft { draft.open() } else if let item { draft = PlannerDraft(item) } }
        .onDisappear { draft?.close() }
        .confirmationDialog("ลบ “\(item?.title ?? "")” เลยไหม", isPresented: $deleting, titleVisibility: .visible) {
            Button("ลบเลย", role: .destructive) { draft?.forget(); dismiss(); Task { try? await Task.sleep(for: .milliseconds(300)); await store.remove(id) } }
            Button("ไม่ลบ", role: .cancel) {}
        } message: { Text("ลบแล้วกู้คืนไม่ได้") }
        .sheet(isPresented: $writing) {
            if let item, let draft {
                ScriptStudio(saved: item.scriptData, product: item.scriptData == nil ? draft.f.title : "", brief: String(draft.f.notes.prefix(600)), saveLabel: "เก็บบทไว้กับคลิปนี้", leave: { after in writing = false; leave(after) }) { try await keep($0, draft) }
            }
        }
    }

    private func scriptCard(_ item: PlannerItem, _ draft: PlannerDraft) -> some View {
        Card(.sky) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("สคริปต์").font(.app(.body, .semibold)).foregroundStyle(.ink)
                    Text(item.scriptData?.hooks.first?.text ?? "ยังไม่มีบทสำหรับคลิปนี้").font(.app(.small)).foregroundStyle(.n700).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button(item.scriptData == nil ? "ให้ Edity เขียน" : "เปิดบท") { draft.flush(); writing = true }.buttonStyle(.line).fixedSize()
            }
        }
    }

    /// writing the words is a step of the clip: an idea moves on, a later step stays
    private func keep(_ script: ScriptData, _ draft: PlannerDraft) async throws {
        var p: PlannerStore.Patch = ["scriptData": JSONValue(encoding: script) ?? .null]
        let idea = draft.f.status == .idea
        if idea { p["status"] = "script" }
        if case .failed(let e) = await store.patch(id, p, quiet: true) { throw e }
        if idea { draft.took(.script) }
    }
}

/// A brand-new item: sent by its button, and asks before what was typed is thrown away.
struct PlannerNewSheet: View {
    @State private var draft: PlannerDraft
    @State private var asking = false
    @Environment(\.dismiss) private var dismiss
    init(kind: PlannerKind, date: String?, title: String) { _draft = State(initialValue: PlannerDraft(new: kind, date: date, title: title)) }

    var body: some View {
        NavigationStack {
            Screen("เพิ่ม\(Labels.plannerKind[draft.f.kind])", closes: true) { PlannerFields(draft: draft) } bottom: {
                ActionButton("เพิ่มรายการ", busy: "กำลังเพิ่ม") {
                    if case .failed(let e) = await PlannerStore.shared.create(try draft.newItem(), quiet: true) { throw e }
                    Toast.show("เพิ่มแล้ว")
                    dismiss()
                }
            }
            .environment(\.onClose) { if draft.typed { asking = true } else { dismiss() } }
        }
        .interactiveDismissDisabled(draft.typed)
        .confirmationDialog("ปิดโดยไม่เพิ่มรายการนี้ไหม", isPresented: $asking, titleVisibility: .visible) {
            Button("ทิ้งที่พิมพ์ไว้", role: .destructive) { dismiss() }
            Button("กลับไปกรอกต่อ", role: .cancel) {}
        }
        .overlay(alignment: .top) { ToastView() }
    }
}
