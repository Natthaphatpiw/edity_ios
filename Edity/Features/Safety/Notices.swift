import SwiftUI

extension Notice {
    var takenDown: Bool { kind == "takedown" }
    var line: String {
        let name = Labels.reportTargets[target.rawValue]
        // a name in Latin letters stands apart from the Thai around it
        let what = name.first?.isASCII == true ? " \(name) " : name
        return takenDown ? "ทีม Edity นำ\(what)ออก" : "ทีม Edity เอา\(what)กลับมาแสดงแล้ว"
    }
    var why: String? { takenDown ? reason.map { Labels.reportReasons[$0.rawValue] } : nil }
}

/// What the Edity team did to something this person posted, on top of both workspaces until they say they have read it.
/// Nothing is asked for while the waiting counts say there is nothing.
struct Notices: View {
    @State private var waiting = Waiting.shared
    var body: some View { if waiting.notices > 0 { NoticesCard().transition(.opacity) } }
}

private struct NoticesCard: View {
    @State private var list = Pages<Paged<Notice>>("/v1/me/notices", size: 5)
    @State private var waiting = Waiting.shared

    var body: some View {
        Card {
            Load(list) { page in
                Rows(page.items) { n in NoticeLine(n: n) { read(n) } }.padding(.vertical, -6)
                MoreRows(list, taps: true)
            } skeleton: { RowSkeleton(rows: 1) }
        }
        .accessibilityElement(children: .contain).accessibilityLabel("ข่าวจากทีม Edity")
        // also when the number changed somewhere else; some may have been read on the website meanwhile
        .task(id: waiting.notices) {
            guard list.value == nil || list.total != waiting.notices else { return }
            await list.load()
            if list.value != nil, !Task.isCancelled { withAnimation(.move) { waiting.noticesLeft(list.total) } }
        }
    }

    private func read(_ n: Notice) {
        withAnimation(.move) {
            list.change { $0.removeAll { $0.id == n.id } }
            waiting.noticesLeft(list.total)
        }
        // the next ones, when all that were here are read
        if list.items.isEmpty, list.total > 0 { Task { await list.load() } }
    }
}

private struct NoticeLine: View {
    let n: Notice
    let done: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            IconTile(.shield)
            VStack(alignment: .leading, spacing: 2) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(n.line).font(.app(.body, .medium)).foregroundStyle(.ink)
                    if !n.title.isEmpty { Text(n.title).font(.app(.body)).foregroundStyle(.n700) }
                    FactLine(n.why, Fmt.thai(n.at))
                }
                .accessibilityElement(children: .combine)
                Beside(spacing: 14) {
                    ActionButton("รับทราบ", busy: "กำลังบันทึก", style: .lineSmall) { try await API.tell("POST", "/v1/me/notices/\(n.id)/read"); done() }
                    if let p = n.path, !p.isEmpty { TextLink("เปิดดู") { Router.shared.open(path: p) }.frame(minHeight: Metrics.touch) }
                }
                .padding(.top, 8)
            }
            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 11)
    }
}
