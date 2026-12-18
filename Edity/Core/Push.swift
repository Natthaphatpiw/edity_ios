import SwiftUI
import UserNotifications

/// APNs is independent from the planner's on-device reminders. No prompt on launch.
final class PushDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken data: Data) {
        RemoteAlerts.shared.received(data.map { String(format: "%02x", $0) }.joined())
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        RemoteAlerts.shared.issue = "ลงทะเบียนไม่ได้ ลองอีกครั้งเมื่ออุปกรณ์พร้อม"
    }
}

@MainActor @Observable
final class RemoteAlerts {
    static let shared = RemoteAlerts()
    static let topics = [
        ("messages", "ข้อความใหม่"), ("orders", "สถานะออเดอร์"), ("reviews", "ความคิดเห็นในงาน"),
        ("payments", "การชำระเงิน"), ("invites", "คำเชิญร่วมงาน"), ("ai", "งานของ Edity")
    ]
    private let defaults = UserDefaults.standard
    private let center = UNUserNotificationCenter.current()
    private var token: String?
    private var work: Task<Void, Never>?
    private var pendingPath: (path: String, device: String?, topic: String?)?
    private(set) var picked: Set<String> = []
    var issue: String?
    var denied = false
    var saving = false
    private var owner: String? { Session.shared.user?.id }
    private var installation: String {
        if let id = defaults.string(forKey: "remote.install") { return id }
        let id = UUID().uuidString
        defaults.set(id, forKey: "remote.install")
        return id
    }
    private var device: String? {
        get { defaults.string(forKey: "remote.device") }
        set { defaults.set(newValue, forKey: "remote.device") }
    }
    private struct Registration: Encodable { let installation: String; let platform: String; let token: String; let topics: [String] }
    private struct Result: Decodable { let device: String }

    private func queueRetirement(_ id: String?) {
        guard let id else { return }
        let pending = defaults.stringArray(forKey: "remote.retire") ?? []
        if !pending.contains(id) { defaults.set(pending + [id], forKey: "remote.retire") }
    }

    private func retirePending() async {
        for id in defaults.stringArray(forKey: "remote.retire") ?? [] {
            var r = URLRequest(url: Hosts.api.appending(path: "/v1/me/devices/retire"))
            r.httpMethod = "POST"
            r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try? JSONEncoder().encode(["device": id, "installation": installation])
            r.timeoutInterval = 5
            if let (_, http) = try? await API.load(r), http.statusCode == 200 {
                let pending = defaults.stringArray(forKey: "remote.retire") ?? []
                defaults.set(pending.filter { $0 != id }, forKey: "remote.retire")
            }
        }
    }

    func resume() async {
        await retirePending()
        guard let id = owner else { return }
        picked = Set(defaults.stringArray(forKey: "remote.topics." + id) ?? [])
        let settings = await center.notificationSettings()
        guard id == owner else { return }
        denied = settings.authorizationStatus == .denied
        if let pending = pendingPath, Session.shared.ready {
            pendingPath = nil
            if !denied && accepts(pending.device, topic: pending.topic) { Router.shared.open(path: pending.path) }
        }
        if picked.isEmpty || denied {
            if device != nil || defaults.bool(forKey: "remote.remove") { schedule(remove: true) }
        } else if AppConfig.shared.values.features?.push == true {
            UIApplication.shared.registerForRemoteNotifications()
            if token != nil { schedule() }
        }
    }

    /// throws what kept the choice from being saved; the choice is then as it was
    func set(_ topic: String, enabled: Bool) async throws {
        guard let id = owner, Self.topics.contains(where: { $0.0 == topic }), !enabled || AppConfig.shared.values.features?.push == true else { throw CancellationError() }
        if enabled {
            guard try await center.requestAuthorization(options: [.alert,.badge,.sound]) else { denied = true; throw APIError(status: 403, message: "ยังไม่ได้อนุญาตให้ Edity แจ้งเตือน เปิดได้ในการตั้งค่าของเครื่อง") }
            guard id == owner else { throw CancellationError() }
            denied = false
            picked.insert(topic)
        } else { picked.remove(topic) }
        defaults.set(Array(picked), forKey: "remote.topics." + id)
        if picked.isEmpty { schedule(remove: true) }
        else if token == nil { UIApplication.shared.registerForRemoteNotifications() }
        else {
            schedule()
            await work?.value
            guard issue != nil, id == owner else { return }
            issue = nil
            if enabled { picked.remove(topic) } else { picked.insert(topic) }
            defaults.set(Array(picked), forKey: "remote.topics." + id)
            throw APIError(status: 0, message: "บันทึกไม่สำเร็จ ลองใหม่อีกครั้ง")
        }
    }

    func received(_ next: String) {
        token = next
        if !picked.isEmpty && !denied && AppConfig.shared.values.features?.push == true { schedule() }
    }

    private func schedule(remove: Bool = false) {
        let previous = work
        let id = owner
        work = Task {
            await previous?.value
            guard let id, id == owner, !Task.isCancelled else { return }
            saving = true
            defer { saving = false }
            do {
                if remove {
                    defaults.set(true, forKey: "remote.remove")
                    queueRetirement(device)
                    device = nil
                    UIApplication.shared.unregisterForRemoteNotifications()
                    token = nil
                    try await API.tell("DELETE", "/v1/me/devices", ["installation": installation])
                } else if let token, !picked.isEmpty {
                    let result: Result = try await API.send("PUT", "/v1/me/devices",
                        Registration(installation: installation, platform: "ios", token: token, topics: picked.sorted()))
                    guard id == owner, !Task.isCancelled else { queueRetirement(result.device); return }
                    device = result.device
                }
                defaults.removeObject(forKey: "remote.remove")
                issue = nil
            } catch { issue = "ยังซิงก์การแจ้งเตือนไม่สำเร็จ เปิดแอปเพื่อลองใหม่" }
        }
    }

    func signOut() async {
        work?.cancel()
        await work?.value
        if !picked.isEmpty || device != nil || defaults.bool(forKey: "remote.remove") {
            let _: JSONValue? = try? await API.send("DELETE", "/v1/me/devices", ["installation": installation], timeout: 5)
        }
        clear()
    }

    func clear() {
        work?.cancel()
        if device != nil || !picked.isEmpty { UIApplication.shared.unregisterForRemoteNotifications() }
        center.removeAllDeliveredNotifications()
        queueRetirement(device)
        device = nil; token = nil; picked = []; pendingPath = nil; issue = nil
        defaults.removeObject(forKey: "remote.remove")
    }

    static func validPath(_ path: String) -> Bool {
        ["/account", "/hub/deals", "/hub/videos", "/studio", "/employer/campaigns", "/employer/packs"].contains(path)
            || path.wholeMatch(of: /\/orders\/[A-Za-z0-9_-]+/) != nil
    }

    func showOnce(_ event: String?, registration: String?, topic: String?) -> Bool {
        guard let event, UUID(uuidString: event) != nil, accepts(registration, topic: topic) else { return false }
        var recent = defaults.stringArray(forKey: "remote.recent") ?? []
        guard !recent.contains(event) else { return false }
        recent.append(event)
        defaults.set(Array(recent.suffix(64)), forKey: "remote.recent")
        return true
    }

    func accepts(_ registration: String?, topic: String?) -> Bool {
        guard let registration, registration == device, let topic, Keychain.read(.api) != nil else { return false }
        return !Session.shared.ready || picked.contains(topic)
    }

    func open(_ path: String, registration: String?, topic: String?) {
        guard Self.validPath(path), accepts(registration, topic: topic) else { return }
        if !Session.shared.ready { pendingPath = (path, registration, topic); return }
        if owner != nil { Router.shared.open(path: path) }
    }
}

struct PushSettings: View {
    @State private var push = RemoteAlerts.shared
    @State private var config = AppConfig.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let ready = config.values.features?.push == true
            Text(ready ? "เลือกเรื่องที่อยากให้แจ้งบนเครื่องนี้" : "ยังไม่เปิดแจ้งเตือนจากระบบ ตั้งเตือนในแพลนเนอร์ได้ตามปกติ")
                .font(.app(.small)).foregroundStyle(.ink2)
            if ready || !push.picked.isEmpty {
                ForEach(RemoteAlerts.topics, id: \.0) { item in
                    SavingSwitch(item.1, on: push.picked.contains(item.0)) { try await push.set(item.0, enabled: $0) }.padding(.vertical, -4)
                        .disabled(!ready && !push.picked.contains(item.0))
                }
                if push.denied {
                    Link("อนุญาตการแจ้งเตือนในการตั้งค่า", destination: URL(string: UIApplication.openSettingsURLString)!)
                }
                if let issue = push.issue { Text(issue).font(.app(.small)).foregroundStyle(.alert) }
            }
        }.padding(.vertical, 12).task { await push.resume() }
    }
}
