import Foundation

extension AuthClient.Device {
    /// the session this phone is using right now
    var isThis: Bool { token == Keychain.read(.api) }

    /// "Chrome, Windows" out of the long text a browser sends
    var name: String {
        let u = userAgent ?? ""
        func first(_ list: [(String, String)]) -> String? { list.first { u.contains($0.0) }?.1 }
        if u.hasPrefix("Edity/") { return u.contains("Android") ? "แอป Edity, Android" : "แอป Edity, iPhone" }
        let browser = first([("Edg", "Microsoft Edge"), ("OPR/", "Opera"), ("SamsungBrowser", "Samsung Internet"), ("Line/", "LINE"), ("FBAN", "Facebook"), ("CriOS", "Chrome"), ("Chrome/", "Chrome"), ("FxiOS", "Firefox"), ("Firefox/", "Firefox"), ("Safari/", "Safari")])
        let system = first([("iPhone", "iPhone"), ("iPad", "iPad"), ("Android", "Android"), ("Windows", "Windows"), ("Mac OS X", "Mac"), ("CrOS", "ChromeOS"), ("Linux", "Linux")])
        return [browser ?? "ไม่ทราบเบราว์เซอร์", system].compactMap { $0 }.joined(separator: ", ")
    }

    var since: String {
        guard let d = createdAt.flatMap(Fmt.date) else { return "" }
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "th_TH")
        f.dateTimeStyle = .named
        return "เข้าสู่ระบบเมื่อ \(f.localizedString(for: min(d, .now), relativeTo: .now))"
    }
}
