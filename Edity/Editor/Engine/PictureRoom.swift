import Foundation

/// How much memory the pictures and drawn letters of a project may hold on to. The system closes an app on a phone with 4 GB or less long before
/// the 340 MB a large phone can spare.
struct PictureRoom: Equatable, Sendable {
    /// bytes of pictures, and of letters, stickers and cut-outs drawn once
    let stills: Int, drawn: Int

    /// `memory` is what the system counts, always a little under the number in the phone's description
    static func of(memory: UInt64) -> PictureRoom {
        let gb: UInt64 = 1 << 30
        if memory < 3 * gb { return PictureRoom(stills: 72 << 20, drawn: 48 << 20) }
        if memory < 5 * gb { return PictureRoom(stills: 110 << 20, drawn: 72 << 20) }
        return PictureRoom(stills: 220 << 20, drawn: 120 << 20)
    }

    static let here = of(memory: ProcessInfo.processInfo.physicalMemory)
}
