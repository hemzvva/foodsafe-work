import FoodSafeFakes
import Testing
@testable import FoodSafeServices

@Suite("Platform seams")
struct PlatformTests {
    @Test("MOTION §4 the five named haptics")
    func hapticNames() {
        #expect(FSHaptic.allCases.map(\.rawValue) == ["selection", "impactLight", "success", "warning", "impactMedium"])
    }

    @Test("the haptics fake records what it played")
    @MainActor func hapticsFake() {
        let haptics = FakeHaptics()
        for haptic in FSHaptic.allCases {
            haptics.play(haptic)
        }
        #expect(haptics.played == FSHaptic.allCases)
    }

    @Test("S-07 R-07-10 the screen-awake fake records both switches")
    @MainActor func screenAwakeFake() {
        let awake = FakeScreenAwake()
        awake.keepOn()
        awake.restore()
        #expect(awake.calls == [.keepOn, .restore])
    }

    @Test("ARCHITECTURE §4 the alarm runner fake records its calls")
    func alarmRunnerFake() async {
        let runner = FakeAlarmRunner()
        await runner.start()
        await runner.run()
        await runner.stop()
        #expect(await runner.calls == [.start, .run, .stop])
    }
}
