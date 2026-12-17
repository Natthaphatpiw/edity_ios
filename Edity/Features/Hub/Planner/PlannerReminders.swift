import Observation
import UserNotifications

/// Reminders of planner items, kept and fired on this phone. Asked for only when someone turns one on.
@MainActor @Observable
final class PlannerReminders {
    static let shared = PlannerReminders()

    enum When: String, CaseIterable, Identifiable {
        case atTime, hour, day
        var id: String { rawValue }
        func label(timed: Bool) -> String { switch self { case .atTime: timed ? "ตอนถึงเวลา" : "เช้าวันนั้น 09:00"; case .hour: "ก่อน 1 ชั่วโมง"; case .day: timed ? "ก่อน 1 วัน" : "เช้าวันก่อนหน้า 09:00" } }
    }

    private(set) var picked: [String: When] = [:]
    @ObservationIgnored private var owner = ""
    private static let prefix = "planner-"
    private var center: UNUserNotificationCenter { .current() }
    private var key: String { "plannerReminders-\(owner)" }

    private func claim() {
        let me = Session.shared.user?.id ?? ""
        guard me != owner else { return }
        owner = me
        picked = (UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]).compactMapValues(When.init)
    }

    /// false when the person does not allow notifications
    func set(_ when: When?, for item: PlannerItem) async -> Bool {
        claim()
        if when != nil {
            let ok = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard ok else { return false }
        }
        picked[item.id] = when
        save()
        plan(item)
        return true
    }

    /// after every change of the planner: moved items ring on their new day, finished and deleted ones never
    func sync(_ items: [PlannerItem]) {
        claim()
        guard !picked.isEmpty else { return }
        let byId = Dictionary(items.map { ($0.id, $0) }) { a, _ in a }
        for id in picked.keys {
            if let i = byId[id] { plan(i) } else { picked[id] = nil; center.removePendingNotificationRequests(withIdentifiers: [Self.prefix + id]) }
        }
        save()
    }

    /// when an item rings; nil when it has no day, is posted, or that moment has passed
    func moment(_ i: PlannerItem, _ when: When) -> Date? {
        guard let day = i.day, i.status != .posted, let d = Fmt.date(day) else { return nil }
        let p = (i.time ?? "09:00").split(separator: ":").compactMap { Int($0) }
        guard p.count == 2, let at = Fmt.calendar.date(bySettingHour: p[0], minute: p[1], second: 0, of: d) else { return nil }
        let fire = switch when { case .atTime: at; case .hour: at.addingTimeInterval(-3600); case .day: Fmt.calendar.date(byAdding: .day, value: -1, to: at) ?? at }
        return fire > .now ? fire : nil
    }

    private func plan(_ i: PlannerItem) {
        let id = Self.prefix + i.id
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let when = picked[i.id], let fire = moment(i, when) else { return }
        let c = UNMutableNotificationContent()
        c.title = i.title
        c.body = [i.day.map { Fmt.thai($0) + (i.time.map { " \($0)" } ?? "") }, i.brand.isEmpty ? nil : i.brand].compactMap { $0 }.joined(separator: " ")
        c.sound = .default
        c.userInfo = ["path": "/hub/planner?item=\(i.id)"]
        // not a calendar trigger: a Thai phone reads its year in the Buddhist era and would never ring
        let t = UNTimeIntervalNotificationTrigger(timeInterval: max(1, fire.timeIntervalSinceNow), repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: c, trigger: t))
    }

    private func save() { UserDefaults.standard.set(picked.mapValues(\.rawValue), forKey: key) }
}

/// Opens the screen a notification is about. Set once when the app starts, so a tap that launches the app counts too.
final class NoticeTaps: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NoticeTaps()
    static func start() { UNUserNotificationCenter.current().delegate = shared }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        if notification.request.trigger is UNPushNotificationTrigger {
            let info = notification.request.content.userInfo
            let device = info["device"] as? String, topic = info["topic"] as? String
            let event = info["id"] as? String
            guard await MainActor.run(body: { RemoteAlerts.shared.showOnce(event, registration: device, topic: topic) }) else { return [] }
        }
        return [.banner, .sound]
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let path = response.notification.request.content.userInfo["path"] as? String else { return }
        if response.notification.request.trigger is UNPushNotificationTrigger {
            let info = response.notification.request.content.userInfo
            let device = info["device"] as? String, topic = info["topic"] as? String
            await MainActor.run { RemoteAlerts.shared.open(path, registration: device, topic: topic) }
        } else { await MainActor.run { Router.shared.open(path: path) } }
    }
}
