import SwiftUI

/// Words that get health, beauty and food ads into trouble, checked while typing against a list on the server.
/// No AI and no credits, so a failed check simply shows nothing. It stands right under its field, in a stack without gaps.
struct ComplianceHints: View {
    let text: String
    @State private var found: [ScriptComplianceFlag] = []
    private struct Answer: Decodable { let flags: [ScriptComplianceFlag] }

    var body: some View {
        let clean = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(4000))
        let shown = found.filter { clean.contains($0.phrase) }
        VStack(spacing: 0) {
            if !shown.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("คำเหล่านี้เสี่ยงผิดกฎโฆษณา").font(.app(.small, .semibold))
                    ForEach(shown, id: \.phrase) { f in
                        Text("“\(f.phrase)” ").font(.app(.small, .semibold)) + Text(f.reason + (f.safeAlternative.isEmpty ? "" : " ลองใช้: \(f.safeAlternative)")).font(.app(.small))
                    }
                    Text("เช็กจากรายการคำที่พบบ่อย ไม่ใช่การรับรองจาก อย.").font(.app(.tiny))
                }
                .foregroundStyle(.warn).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.warnTint, in: .rect(cornerRadius: 16, style: .continuous)).padding(.top, 12)
            }
        }
        .task(id: clean) {
            guard clean.count >= 4, Session.shared.signedIn else { return }
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled, let a: Answer = try? await API.send("POST", "/v1/ai-tools/compliance", ["text": clean]) else { return }
            found = a.flags
        }
    }
}
