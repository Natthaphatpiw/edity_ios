import Testing
@testable import Edity
import Foundation

struct EditorTests {
    @Test func easing() { #expect(EditorChecks.easing() == []) }
    @Test func animationsTransitionsAndMotion() { #expect(EditorChecks.moves() == []) }
    @Test func keyframesCurvesAndNoise() { #expect(EditorChecks.keys() == []) }
    @Test func timelineRules() { #expect(EditorChecks.timeline() == []) }
    @Test func timelineClock() { #expect(EditorChecks.clock() == []) }
}
