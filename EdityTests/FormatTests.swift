import AVFoundation
import CoreGraphics
import Foundation
import Testing
@testable import Edity

private final class FormatBundle {}

extension MediaFolder {
/// The project format of 2026-12-19: graphs between keys, transitions that mix two clips, sound taken out of a video.
/// The numbers are in `FormatValues`, worked out from docs/EDITOR_FORMAT.md 2.4, 2.6 and 4.3.
struct FormatTests {
    private static func far(_ a: Double, _ b: Double, _ by: Double = 6e-5) -> Bool { !(abs(a - b) <= by) }

    // MARK: graphs

    @Test func everyGraphFollowsTheDocument() {
        var wrong: [String] = []
        for line in FormatValues.graphs.split(separator: "\n").map(String.init) {
            if line.hasPrefix("custom") {
                let curve = line[line.index(after: line.firstIndex(of: "[")!)..<line.firstIndex(of: "]")!].split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces))! }
                let want = line[line.index(after: line.firstIndex(of: "]")!)...].split(separator: " ").map { Double($0)! }
                for (p, v) in zip([0.1, 0.25, 0.5, 0.75, 0.9], want) where Self.far(Ease.named(.custom, curve: curve, p), v) { wrong.append("\(curve) at \(p): \(Ease.named(.custom, curve: curve, p)) not \(v)") }
                continue
            }
            let words = line.split(separator: " ").map(String.init)
            for (p, v) in zip([0, 0.1, 0.25, 0.5, 0.75, 0.9, 1], words.dropFirst().map { Double($0)! }) where Self.far(Ease.named(KeyEase(rawValue: words[0]), p), v) {
                wrong.append("\(words[0]) at \(p): \(Ease.named(KeyEase(rawValue: words[0]), p)) not \(v)")
            }
        }
        #expect(wrong == [])
        #expect(FormatValues.graphs.split(separator: "\n").count == 21)
        #expect(Set(KeyEase.all.map(\.rawValue)).subtracting(["custom"]) == Set(FormatValues.graphs.split(separator: "\n").compactMap { $0.split(separator: " ").first.map(String.init) }).subtracting(["custom"]))
    }

    @Test func whatCannotBeReadIsAStraightLine() {
        #expect(Ease.named(KeyEase(rawValue: "from-the-future"), 0.3) == 0.3)
        #expect(Ease.named(.custom, curve: nil, 0.3) == 0.3)
        #expect(Ease.named(.custom, curve: [0.3, 1], 0.3) == 0.3)
        #expect(Ease.named(.custom, curve: [0.3, .nan, 0.6, 1], 0.3) == 0.3)
        // x outside 0...1 is held inside when the curve is followed, and when it is stored
        #expect(Ease.bezier([-3, 0, 4, 1], 0.5) == Ease.bezier([0, 0, 1, 1], 0.5))
        #expect(Ease.clean([-3, -4, 4, 3.14159]) == [0, -1, 1, 2])
        #expect(Ease.clean([0.12345, 0.5, 0.5, 0.98765]) == [0.123, 0.5, 0.5, 0.988])
    }

    @Test func keysFollowTheirGraphAndStayInsideTheirLimits() {
        let own = [PropKey(t: 0, v: 1, ease: .custom, curve: [0.3, -0.4, 0.6, 1.6]), PropKey(t: 1.5, v: 1.4)]
        #expect(!Self.far(Keyframes.value(own, at: 0.375, base: 9), 1 + 0.4 * 0.1113))
        #expect(!Self.far(Keyframes.value(own, at: 1.125, base: 9), 1 + 0.4 * 1.0722))
        var c = Clip(type: "image", transform: .normal, id: "c", start: 0, duration: 2)
        // back-in dips below the start, back-out passes the end
        c.keys = ["scale": [PropKey(t: 0, v: 0.02, ease: .backIn), PropKey(t: 1, v: 1)], "opacity": [PropKey(t: 0, v: 0, ease: .backOut), PropKey(t: 1, v: 1)], "x": [PropKey(t: 0, v: 0, ease: .backOut), PropKey(t: 1, v: 1)]]
        let at = Keyframes.place(c, at: 0.5)
        #expect(at.scale == 0.01)
        #expect(at.opacity == 1)
        #expect(!Self.far(at.x, 1.0877))
    }

    @Test func editsKeepACurve() {
        var c = Clip(type: "image", transform: .normal, id: "c", start: 0, duration: 4)
        let curve = [0.3, -0.4, 0.6, 1.6]
        c.keys = ["x": [PropKey(t: 0, v: 0.2, ease: .custom, curve: curve), PropKey(t: 2, v: 0.8)]]
        #expect(Keyframes.write(c, at: 0, ["x": 0.3]).keys?["x"]?[0].curve == curve)
        #expect(Keyframes.move(c, from: 0, to: 0.5).keys?["x"]?[0].curve == curve)
        #expect(Keyframes.shifted(c.keys, by: -0.5)?["x"]?[0].curve == curve)
        #expect(Keyframes.scaled(c.keys, by: 2)?["x"]?[0].curve == curve)
        #expect(TimelineOps.split(Self.onMain(c), "c", at: 1).0.clips.allSatisfy { $0.keys?["x"]?[0].curve == curve })
        // another graph takes the curve away with it
        let plain = Keyframes.setEase(c, "x", at: 0.5, .bounceOut).keys?["x"]?[0]
        #expect(plain?.ease == .bounceOut && plain?.curve == nil)
        #expect(Keyframes.easeAt(c, "x", at: 0.5) == .custom)
    }

    private static func onMain(_ c: Clip) -> Project {
        var p = TimelineOps.create("t"), c = c
        c.trackId = p.main.id
        p.clips = [c]
        return p
    }

    // MARK: the two layers of a cut

    @Test func cutsPlaceTheirLayersAsTheDocumentSays() {
        var wrong: [String] = []
        let lines = FormatValues.cuts.split(separator: "\n").map(String.init)
        for line in lines {
            let parts = line.components(separatedBy: " ; "), head = parts[0].split(separator: " ").map(String.init)
            let got = CutMix.steps(TransitionType(rawValue: head[1]), Double(head[0])!, hasA: head[2] == "both", 1080, 1920, pivot: CGPoint(x: 540, y: 960)).map(Self.words)
            let want = parts.dropFirst().map { part -> (String, [String: Double]) in
                let cut = part.firstIndex(of: " ")!
                return (String(part[..<cut]), (try? JSONDecoder().decode([String: Double].self, from: Data(part[cut...].utf8))) ?? [:])
            }
            guard got.map(\.0) == want.map(\.0) else { wrong.append("\(parts[0]): draws \(got.map(\.0)) not \(want.map(\.0))"); continue }
            for (g, w) in zip(got, want) {
                for name in Set(g.1.keys).union(w.1.keys) where Self.far(g.1[name] ?? Self.rest(name), w.1[name] ?? Self.rest(name)) { wrong.append("\(parts[0]) \(g.0) \(name): \(g.1[name] ?? Self.rest(name)) not \(w.1[name] ?? Self.rest(name))") }
            }
        }
        #expect(wrong == [])
        #expect(lines.count == 56)
        // all twenty: the nineteen that mix, and the straight cut
        #expect(CutMix.types.union([.none]) == Set(TransitionType.all))
    }

    private static func rest(_ name: String) -> Double { name == "alpha" || name == "scale" ? 1 : 0 }

    private static func words(_ s: CutMix.Step) -> (String, [String: Double]) {
        func of(_ p: CutMix.Place) -> [String: Double] { ["alpha": p.alpha.clamped(0...1), "dx": p.dx, "dy": p.dy, "scale": p.scale, "rot": p.rot, "blur": p.blur] }
        switch s {
        case .a(let p): return ("a", of(p))
        case .b(let p, let only):
            var d = of(p)
            switch only {
            case .rect(let r): d.merge(["x": r.minX, "y": r.minY, "w": r.width, "h": r.height]) { $1 }
            case .circle(let c, let r): d.merge(["cx": c.x, "cy": c.y, "r": r]) { $1 }
            case nil: break
            }
            return ("b", d)
        case .fill(let white, let alpha): return ("fill", ["white": white ? 1 : 0, "alpha": alpha.clamped(0...1)])
        }
    }

    @Test func cutsAreFoundWhereTwoPicturesMeet() {
        var p = TimelineOps.create("t")
        func clip(_ id: String, _ start: Double, _ length: Double, row: String? = nil) -> Clip {
            Clip(type: "image", transform: .normal, id: id, trackId: row ?? p.main.id, start: start, duration: length)
        }
        var b = clip("b", 2, 3), d = clip("d", 6, 0.3), e = clip("e", 2, 2, row: "over")
        b.transition = ClipTransition(type: .circle, duration: 0.8)
        d.transition = ClipTransition(type: .fade, duration: 0.8)
        e.transition = ClipTransition(type: .fade, duration: 0.5)
        p.clips = [clip("a", 0, 2.0004), b, d, e]
        let cuts = Cuts(p)
        #expect(cuts.out["b"]?.id == "a")
        // a gap before it, and another row: nothing goes out
        #expect(cuts.out["d"] == nil && cuts.out["e"] == nil)
        #expect(!Self.far(cuts.shownUntil(p.clips[0]), 2.8))
        #expect(cuts.shownUntil(b) == 5)
        #expect(Cuts.span(d) == 0.3)
        #expect(!Self.far(Cuts.progress(b, at: 2.2) ?? -1, 0.25))
        #expect(Cuts.progress(b, at: 2.81) == nil && Cuts.progress(b, at: 1.9) == nil)
        // a type from a newer Edity is a straight cut
        b.transition = ClipTransition(type: TransitionType(rawValue: "page-curl"), duration: 0.8)
        #expect(Cuts.progress(b, at: 2.2) == nil)
        // the timeline keeps its length
        #expect(!Self.far(p.length, 6.3))
    }

    // MARK: one mixed frame

    private static let size = CGSize(width: 108, height: 192)

    private static func colour(_ id: String, _ r: Int, _ g: Int, _ b: Int) -> MediaAsset {
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        let c = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 32, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        c.setFillColor(CGColor(colorSpace: space, components: [CGFloat(r) / 255, CGFloat(g) / 255, CGFloat(b) / 255, 1])!)
        c.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        let data = NSMutableData()
        let to = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(to, c.makeImage()!, nil)
        CGImageDestinationFinalize(to)
        return MediaAsset(id: id, kind: .image, name: id, url: "data:image/png;base64," + (data as Data).base64EncodedString(), width: 8, height: 8)
    }

    /// red for a second, then blue coming in through `type` over 0.8 s
    private static func redThenBlue(_ type: TransitionType) -> Project {
        var p = TimelineOps.create("cut")
        let red = colour("ast_red", 255, 0, 0), blue = colour("ast_blue", 0, 0, 255)
        p.assets = [red, blue]
        var a = TimelineOps.imageClip(red, at: 0, duration: 1), b = TimelineOps.imageClip(blue, at: 1, duration: 2)
        (a.trackId, b.trackId) = (p.main.id, p.main.id)
        b.transition = ClipTransition(type: type, duration: 0.8)
        p.clips = [a, b]
        return p
    }

    /// the frame as the player and the export draw it, as red, green, blue of the px at (x, y) from the top left
    private static func frame(_ p: Project, at t: Double) async throws -> (Int, Int) -> [Int] {
        let image = try #require(await VideoExport.still(of: p, at: t, size: size))
        return try pixels(image)
    }

    private static func pixels(_ image: CGImage) throws -> (Int, Int) -> [Int] {
        let w = image.width, h = image.height
        let c = try #require(CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let data = Data(bytes: try #require(c.data), count: w * h * 4)
        return { x, y in (0..<3).map { Int(data[(y * w + x) * 4 + $0]) } }
    }

    private static func near(_ a: [Int], _ b: [Int], by: Int = 6) -> Bool { zip(a, b).allSatisfy { abs($0 - $1) <= by } }
    private static let red = [255, 0, 0], blue = [0, 0, 255]

    @Test func fadeMixesBothClips() async throws {
        // p = 0.25: B over A at alpha in-out(0.25) = 0.0625
        let early = try await Self.frame(Self.redThenBlue(.fade), at: 1.2)
        #expect(Self.near(early(54, 96), [239, 0, 16], by: 3))
        // p = 0.6: 0.744
        let late = try await Self.frame(Self.redThenBlue(.fade), at: 1.48)
        #expect(Self.near(late(54, 96), [65, 0, 190], by: 3))
        #expect(Self.near(late(3, 3), late(104, 188), by: 1))
    }

    @Test func slideLeftPushesTheOldClipOut() async throws {
        // p = 0.25: out = 0.578125, so B's left edge stands at (1 - out) * 108 = 45.56 and A fills what is left of it
        let at = try await Self.frame(Self.redThenBlue(.slideLeft), at: 1.2)
        for y in [4, 96, 188] {
            #expect(Self.near(at(20, y), Self.red))
            #expect(Self.near(at(43, y), Self.red))
            #expect(Self.near(at(48, y), Self.blue))
            #expect(Self.near(at(100, y), Self.blue))
        }
    }

    @Test func wipeRightOpensFromTheLeft() async throws {
        // p = 0.6: B inside 0 ..< in-out(0.6) * 108 = 80.35, A beyond
        let at = try await Self.frame(Self.redThenBlue(.wipeRight), at: 1.48)
        for y in [4, 96, 188] {
            #expect(Self.near(at(3, y), Self.blue))
            #expect(Self.near(at(78, y), Self.blue))
            #expect(Self.near(at(83, y), Self.red))
            #expect(Self.near(at(104, y), Self.red))
        }
    }

    @Test func circleOpensFromTheMiddle() async throws {
        // p = 0.6: radius 0.744 * hypot(54, 96) = 81.95 around (54, 96)
        let at = try await Self.frame(Self.redThenBlue(.circle), at: 1.48)
        #expect(Self.near(at(54, 96), Self.blue))
        #expect(Self.near(at(54, 17), Self.blue))
        #expect(Self.near(at(54, 11), Self.red))
        #expect(Self.near(at(54, 181), Self.red))
        #expect(Self.near(at(2, 2), Self.red) && Self.near(at(105, 189), Self.red))
        // across the middle the frame is narrower than the circle
        #expect(Self.near(at(1, 96), Self.blue) && Self.near(at(106, 96), Self.blue))
        // before the cut and after the transition nothing is mixed
        let before = try await Self.frame(Self.redThenBlue(.circle), at: 0.98), after = try await Self.frame(Self.redThenBlue(.circle), at: 1.81)
        #expect(Self.near(before(54, 96), Self.red) && Self.near(before(2, 2), Self.red))
        #expect(Self.near(after(54, 96), Self.blue) && Self.near(after(2, 2), Self.blue))
    }

    @Test func aTypeFromANewerEdityIsAStraightCut() async throws {
        let at = try await Self.frame(Self.redThenBlue(TransitionType(rawValue: "page-curl")), at: 1.2)
        #expect(Self.near(at(54, 96), Self.blue) && Self.near(at(2, 2), Self.blue))
    }

    // MARK: footage past the out-point

    /// one second of red with 440 Hz, then one second of blue with 880 Hz
    private static func film(_ id: String = MediaFile.newId("ast")) throws -> (MediaAsset, URL) {
        let fixture = try #require(Bundle(for: FormatBundle.self).url(forResource: "edity-cut-source", withExtension: "mp4"))
        let path = MediaFile.folder.appending(path: "\(id).mp4")
        try? FileManager.default.removeItem(at: path)
        try FileManager.default.copyItem(at: fixture, to: path)
        return (MediaAsset(id: id, kind: .video, name: "fixture", duration: 2, width: 180, height: 320, hasAudio: true), path)
    }

    @Test func theClipGoingOutPlaysOnPastItsEnd() async throws {
        let (film, path) = try Self.film()
        defer { try? FileManager.default.removeItem(at: path) }
        let green = Self.colour("ast_green", 0, 255, 0)
        var p = TimelineOps.create("tail")
        p.assets = [film, green]
        // red footage until its out-point at 0.9 s of the file; the file turns blue at 1 s
        var a = TimelineOps.videoClip(film, at: 0, from: 0.5, to: 0.9), b = TimelineOps.imageClip(green, at: 0.4, duration: 2)
        (a.trackId, b.trackId) = (p.main.id, p.main.id)
        b.transition = ClipTransition(type: .slideLeft, duration: 0.4)
        p.clips = [a, b]
        // p = 0.125: A is left of 72 and its file is at 0.95 s, still red
        let still = try await Self.frame(p, at: 0.45)
        #expect(still(10, 96)[0] > 150 && still(10, 96)[2] < 90)
        // p = 0.5: A is left of 13.5 and its file is at 1.1 s: blue, not the red of its last frame inside the clip
        let on = try await Self.frame(p, at: 0.6)
        #expect(on(6, 96)[2] > 150 && on(6, 96)[0] < 90)
        #expect(Self.near(on(60, 96), [0, 255, 0]))
        // a file with no more footage holds its last frame instead of going black
        p.clips[0] = { var c = TimelineOps.videoClip(film, at: 0, from: 1.5, to: 1.9); c.trackId = p.main.id; return c }()
        let held = try await Self.frame(p, at: 0.6)
        #expect(held(6, 96)[2] > 150 && held(6, 96)[0] < 90)
        #expect(!Self.far(p.length, 2.4))
    }

    @Test func exportMixesTheCutAndKeepsItsLength() async throws {
        let (film, path) = try Self.film()
        defer { try? FileManager.default.removeItem(at: path) }
        var p = TimelineOps.create("export")
        p.assets = [film]
        var red = TimelineOps.videoClip(film, at: 0, from: 0.2, to: 0.7), blue = TimelineOps.videoClip(film, at: 0.5, from: 1.3, to: 1.8)
        (red.trackId, blue.trackId) = (p.main.id, p.main.id)
        blue.transition = ClipTransition(type: .wipeRight, duration: 0.4)
        p.clips = [red, blue]
        let file = try await VideoExport.run(project: p, size: CGSize(width: 180, height: 320), fps: 30)
        defer { try? FileManager.default.removeItem(at: file) }
        let movie = AVURLAsset(url: file)
        // two clips of half a second: the transition takes nothing away
        #expect(abs(try await movie.load(.duration).seconds - 1) < 1 / 30.0)
        let images = AVAssetImageGenerator(asset: movie)
        (images.requestedTimeToleranceBefore, images.requestedTimeToleranceAfter) = (.zero, .zero)
        // frame 21 is 0.7 s: p = 0.5, B inside the left half, A beyond with its footage at 0.9 s, still red
        let (image, _) = try await images.image(at: CMTime(value: 21, timescale: 30))
        let at = try Self.pixels(image)
        #expect(at(30, 160)[2] > 150 && at(30, 160)[0] < 90)
        #expect(at(150, 160)[0] > 150 && at(150, 160)[2] < 90)
        // frame 12 is 0.4 s, before the cut: red everywhere. Frame 28 is after the transition: blue everywhere
        let before = try Self.pixels(try await images.image(at: CMTime(value: 12, timescale: 30)).0), after = try Self.pixels(try await images.image(at: CMTime(value: 28, timescale: 30)).0)
        #expect(before(30, 160)[0] > 150 && before(150, 160)[0] > 150)
        #expect(after(30, 160)[2] > 150 && after(150, 160)[2] > 150)
    }

    // MARK: sound

    /// how loud the mix is between two moments, 0...1
    private static func level(_ mix: SoundMix, _ from: Double, _ to: Double) -> Double {
        let first = Int(from * SoundFile.rate), count = Int((to - from) * SoundFile.rate)
        var out = [Float](repeating: 0, count: count * 2)
        mix.fill(&out, from: first, count: count)
        return sqrt(out.reduce(0) { $0 + Double($1 * $1) } / Double(out.count))
    }

    @Test func soundTakenOutOfAVideoPlaysAndCountsAsSpeech() async throws {
        let (film, path) = try Self.film()
        defer { try? FileManager.default.removeItem(at: path) }
        let sound = try #require(await SoundFile.of(path, id: film.id))
        var p = TimelineOps.create("sound")
        p.assets = [film]
        let row = TimelineTrack(id: "trk_a", kind: .audio, name: "เสียง"), other = TimelineTrack(id: "trk_b", kind: .audio, name: "เสียง 2")
        p.tracks += [row, other]
        // an audio clip whose file is a video: it sounds
        var music = TimelineOps.audioClip(film, at: 0)
        (music.trackId, music.duration, music.role, music.duck) = (row.id, 2, "music", true)
        p.clips = [music]
        let alone = Self.level(SoundMix(p) { _ in sound }, 1.2, 1.6)
        #expect(alone > 0.01)
        #expect(SoundMix.sounding(p).map(\.id) == [music.id])
        // a voice clip speaks from 1 s on: the music gives way to 0.32 of its level, and is untouched well before
        var voice = TimelineOps.audioClip(film, at: 1)
        (voice.trackId, voice.duration, voice.role, voice.volume, voice.duck) = (other.id, 1, "voice", 0.0001, true)
        p.clips = [music, voice]
        let mix = SoundMix(p) { _ in sound }
        #expect(abs(Self.level(mix, 1.2, 1.6) / alone - 0.32) < 0.01)
        let start = Self.level(SoundMix(TimelineOps.change(p, voice.id) { $0.role = "sfx" }) { _ in sound }, 0.2, 0.6)
        #expect(abs(Self.level(mix, 0.2, 0.6) / start - 1) < 0.01)
        // without the role nothing is speech here, and the music stays up
        #expect(abs(Self.level(SoundMix(TimelineOps.change(p, voice.id) { $0.role = "sfx" }) { _ in sound }, 1.2, 1.6) / alone - 1) < 0.01)
        // a voice never gives way to itself, whatever its switch says
        p.clips = [TimelineOps.change(p, voice.id) { $0.volume = 1 }.clip(voice.id)!]
        let said = Self.level(SoundMix(p) { _ in sound }, 1.2, 1.6)
        p.clips[0].duck = false
        #expect(abs(said / Self.level(SoundMix(p) { _ in sound }, 1.2, 1.6) - 1) < 0.001)
        #expect(said > 0.01)
    }

    @Test func soundTakenOutOfAVideoIsExported() async throws {
        let (film, path) = try Self.film()
        defer { try? FileManager.default.removeItem(at: path) }
        let black = Self.colour("ast_black", 0, 0, 0)
        var p = TimelineOps.create("export sound")
        p.assets = [film, black]
        var picture = TimelineOps.imageClip(black, at: 0, duration: 1), voice = TimelineOps.audioClip(film, at: 0)
        picture.trackId = p.main.id
        p.tracks.append(TimelineTrack(id: "trk_a", kind: .audio, name: "เสียง"))
        (voice.trackId, voice.duration, voice.role) = ("trk_a", 1, "voice")
        p.clips = [picture, voice]
        let file = try await VideoExport.run(project: p, size: CGSize(width: 180, height: 320), fps: 30)
        defer { try? FileManager.default.removeItem(at: file) }
        let heard = try #require(await SoundFile.of(file, id: "heard-\(UUID().uuidString.prefix(6))"))
        #expect(abs(heard.seconds - 1) < 0.1)
        #expect((heard.peaks.max() ?? 0) > 0.05)
    }

    // MARK: a project from the website

    @Test func aWebProjectOpensShowsAndIsSavedUnchanged() async throws {
        let raw = Data(FormatValues.webProject.utf8)
        let p = try JSONDecoder().decode(Project.self, from: raw)
        let b = try #require(p.clip("clp_b"))
        #expect(b.transition == ClipTransition(type: .circle, duration: 0.8))
        #expect(b.keys?["scale"]?.first == PropKey(t: 0, v: 1, ease: .custom, curve: [0.3, -0.4, 0.6, 1.6]))
        #expect(b.keys?["x"]?.first?.ease == .elasticOut)
        #expect(p.clip("clp_voice")?.role == "voice" && p.asset(p.clip("clp_voice")?.assetId)?.kind == .video)

        // saved as the app saves it, nothing is lost and nothing is added
        let saved = try JSONEncoder().encode(p)
        #expect(Unread.parts(of: raw) == nil)
        let before = try JSONSerialization.jsonObject(with: raw) as! NSDictionary, after = try JSONSerialization.jsonObject(with: saved) as! NSDictionary
        #expect(before == after, "\(Self.changes(before, after))")
        // and again after an edit that touches the keyed clip
        let edited = TimelineOps.change(p, "clp_b") { $0 = Keyframes.write($0, at: 1.5, ["scale": 1.4]) }
        #expect(try JSONSerialization.jsonObject(with: JSONEncoder().encode(edited)) as! NSDictionary == before)

        // shown: 0.48 s into the circle the middle is the clip coming in and the corners are still the one going out
        let at = try await Self.frame(p, at: 1.48)
        #expect(Self.near(at(54, 96), Self.blue))
        #expect(Self.near(at(2, 2), Self.red) && Self.near(at(105, 189), Self.red))
        // its own curve moves the size: 1 + 0.4 * bezier(0.32)
        let lt = 0.48, size = Keyframes.place(b, at: lt).scale
        #expect(!Self.far(size, 1 + 0.4 * (Ease.bezier([0.3, -0.4, 0.6, 1.6], lt / 1.5) ?? 9)))
        #expect(size > 1.05 && size < 1.2)
    }

    private static func changes(_ a: Any, _ b: Any, _ path: String = "") -> [String] {
        if let a = a as? [String: Any], let b = b as? [String: Any] { return Set(a.keys).union(b.keys).sorted().flatMap { k in a[k] == nil ? ["\(path).\(k) added"] : b[k] == nil ? ["\(path).\(k) lost"] : changes(a[k]!, b[k]!, "\(path).\(k)") } }
        if let a = a as? [Any], let b = b as? [Any] { return a.count != b.count ? ["\(path) has \(b.count) rows, not \(a.count)"] : zip(a, b).enumerated().flatMap { changes($1.0, $1.1, "\(path)[\($0)]") } }
        return (a as? NSObject) == (b as? NSObject) ? [] : ["\(path): \(b) not \(a)"]
    }
}
}
