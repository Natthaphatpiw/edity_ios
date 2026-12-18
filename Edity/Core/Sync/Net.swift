import Foundation
import Network
import Observation

/// The line to the internet, as far as sending footage depends on it: whether there is one, and whether it is mobile data.
@MainActor @Observable
final class Net {
    static let shared = Net()

    private(set) var online = true
    /// mobile data, or another phone's hotspot
    private(set) var metered = false
    /// the person allows footage over mobile data too
    var mobile = UserDefaults.standard.bool(forKey: "syncOnMobile") { didSet { UserDefaults.standard.set(mobile, forKey: "syncOnMobile"); if mobile != oldValue { Projects.shared.sync.lineChanged() } } }
    var files: Bool { online && (!metered || mobile) }

    @ObservationIgnored private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = { path in
            let (on, dear) = (path.status == .satisfied, path.isExpensive)
            Task { @MainActor in Net.shared.take(on, dear) }
        }
        monitor.start(queue: .global(qos: .utility))
    }

    private func take(_ on: Bool, _ dear: Bool) {
        #if DEBUG
        // the simulator has no mobile data: `-EdityMetered YES` stands in for it
        let dear = dear || UserDefaults.standard.bool(forKey: "EdityMetered")
        #endif
        let before = files
        (online, metered) = (on, dear)
        if files, !before { Projects.shared.sync.lineChanged() }
    }
}
