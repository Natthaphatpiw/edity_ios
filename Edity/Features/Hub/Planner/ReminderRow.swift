import SwiftUI

/// A reminder on this phone, for an item that has a day.
struct ReminderRow: View {
    let item: PlannerItem
    @State private var reminders = PlannerReminders.shared
    @State private var refused = false

    var body: some View {
        let timed = item.time != nil, when = reminders.picked[item.id], name = when?.label(timed: timed) ?? "ไม่เตือน"
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 14) {
                IconTile(.bell)
                VStack(alignment: .leading, spacing: 1) {
                    Text("เตือนในเครื่องนี้").font(.app(.body, .medium)).foregroundStyle(.ink)
                    Text(note(when)).font(.app(.small)).foregroundStyle(.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Menu {
                    Picker("เตือน", selection: Binding { when } set: { pick($0) }) {
                        Text("ไม่เตือน").tag(PlannerReminders.When?.none)
                        ForEach(PlannerReminders.When.allCases.filter { timed || $0 != .hour }) { w in Text(w.label(timed: timed)).tag(PlannerReminders.When?.some(w)) }
                    }
                } label: {
                    HStack(spacing: 6) { Text(name).font(.app(.small, .medium)).lineLimit(1); Image(systemName: "chevron.down").font(.system(size: 11, weight: .semibold)) }
                        .foregroundStyle(.ink).padding(.horizontal, 14).frame(minHeight: Metrics.touch).background(.n100, in: .capsule)
                }
                .disabled(item.day == nil || item.status == .posted)
                .accessibilityLabel("เตือน").accessibilityValue(name)
            }
            if refused {
                Note("ยังเตือนไม่ได้ เพราะปิดการแจ้งเตือนของ Edity ไว้", .warn)
                TextLink("เปิดในการตั้งค่า") { if let u = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(u) } }
            }
        }
    }

    private func note(_ when: PlannerReminders.When?) -> String {
        if item.status == .posted { return "โพสต์แล้ว ไม่ต้องเตือน" }
        if item.day == nil { return "ใส่วันที่ก่อน จึงตั้งเตือนได้" }
        guard let when else { return "ยังไม่ได้ตั้ง" }
        return reminders.moment(item, when).map { "จะเตือน " + Fmt.thai($0, time: true) } ?? "เลยเวลาเตือนแล้ว"
    }

    private func pick(_ w: PlannerReminders.When?) {
        Task {
            let ok = await reminders.set(w, for: item)
            withAnimation(.move) { refused = !ok }
            if ok, w != nil { Haptic.done() }
        }
    }
}
