import Foundation
import Security

/// The two strings of one sign-in (docs/MOBILE_API.md 2.5), kept on this device only.
enum Keychain {
    enum Key: String { case api = "api-token", auth = "auth-token" }

    private static let service = "com.edity.app.session"
    nonisolated(unsafe) private static var cache: [Key: String?] = [:]
    private static let lock = NSLock()

    static func read(_ key: Key) -> String? {
        lock.withLock {
            if let hit = cache[key] { return hit }
            var q = base(key)
            q[kSecReturnData] = true
            var out: CFTypeRef?
            let v = SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess ? (out as? Data).flatMap { String(data: $0, encoding: .utf8) } : nil
            cache[key] = .some(v)
            return v
        }
    }

    static func write(_ key: Key, _ value: String?) {
        lock.withLock {
            SecItemDelete(base(key) as CFDictionary)
            if let value {
                var q = base(key)
                q[kSecValueData] = Data(value.utf8)
                q[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
                SecItemAdd(q as CFDictionary, nil)
            }
            cache[key] = .some(value)
        }
    }

    private static func base(_ key: Key) -> [CFString: Any] {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: service + "." + (Hosts.web.host() ?? ""), kSecAttrAccount: key.rawValue]
    }
}
