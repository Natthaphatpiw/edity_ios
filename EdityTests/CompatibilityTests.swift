import Foundation
import Testing
@testable import Edity

/// Small phones: how much is kept in memory, and whether there is room for a file.
struct CompatibilityTests {
    private let gb: UInt64 = 1 << 30

    @Test func smallPhonesHoldFewerPictures() {
        let se = PictureRoom.of(memory: 3_900_000_000), large = PictureRoom.of(memory: 12 * gb)
        #expect(se.stills < large.stills && se.drawn < large.drawn)
        #expect(PictureRoom.of(memory: 2 * gb).stills < se.stills)
    }

    @Test func oldestGoesFirst() {
        let k = Keep<Int>(bytes: 100)
        for i in 0..<5 { k.next(); k.set(i, i, bytes: 30) }
        #expect(k[0] == nil && k[1] == nil)
        #expect(k[3] == 3 && k[4] == 4)
    }

    /// Eight photos on one screen must not push each other out, or every frame would read them all again.
    @Test func whatIsOnScreenStays() {
        let k = Keep<Int>(bytes: 100)
        var read = 0
        for _ in 0..<3 {
            k.next()
            for i in 0..<8 where k[i] == nil { k.set(i, i, bytes: 30); read += 1 }
        }
        #expect(read == 8)
        for _ in 0..<3 { k.next() }
        k.set(99, 99, bytes: 30)
        #expect(k[0] == nil && k[99] == 99)
    }

    @Test func fullPhoneIsToldBeforeTheExport() {
        #expect(VideoExport.isTooBig(60_000_000, free: 100_000_000))
        #expect(!VideoExport.isTooBig(60_000_000, free: 400_000_000))
        // a phone that does not say what is free is not stopped
        #expect(!VideoExport.isTooBig(60_000_000, free: nil))
        #expect(!VideoExport.isTooBig(60_000_000, free: 0))
        #expect((VideoExport.freeSpace() ?? 0) > 0)
    }
}
