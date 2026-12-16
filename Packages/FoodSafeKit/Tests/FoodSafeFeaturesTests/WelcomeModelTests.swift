import Testing
import FoodSafeCore
import FoodSafeFeatures

@Suite("S-01 Welcome, A-01")
@MainActor
struct WelcomeModelTests {
    @Test("A-01-1 a fresh install shows S-01 and no tab")
    func freshInstall() throws {
        let store = try FeatureSupport.store()
        let settings = try store.settings()
        #expect(!settings.welcomeDone)
        #expect(LaunchRoute.decide(welcomeDone: settings.welcomeDone, starterDone: settings.starterDone) == .welcome)
    }

    @Test("A-01-2 Get Started stores the flag and a new launch goes to S-14")
    func getStarted() async throws {
        let store = try FeatureSupport.store()
        var passed = false
        let model = WelcomeModel(store: store) { passed = true }

        await model.getStarted()

        #expect(model.isPassed)
        #expect(model.errorText == nil)
        #expect(passed)
        let settings = try store.settings()
        #expect(settings.welcomeDone)
        #expect(LaunchRoute.decide(welcomeDone: settings.welcomeDone, starterDone: settings.starterDone) == .starter)
    }

    @Test("R-01-3 a failed write keeps S-01 and shows E-06")
    func failedWrite() async throws {
        let commit = CommitBox()
        let store = try FeatureSupport.store(commit: commit)
        commit.fails = true
        var passed = false
        let model = WelcomeModel(store: store) { passed = true }

        await model.getStarted()

        #expect(!model.isPassed)
        #expect(!passed)
        #expect(model.errorText == Copy.saveFailed)
        #expect(!(try store.settings().welcomeDone))
    }

    @Test("A-01-4 with both flags S-01 cannot be reached")
    func bothDone() throws {
        let store = try FeatureSupport.store()
        try store.setWelcomeDone()
        try store.applyStarter([], today: FeatureSupport.clock().today(), at: 0)
        let settings = try store.settings()
        #expect(LaunchRoute.decide(welcomeDone: settings.welcomeDone, starterDone: settings.starterDone) == .tabs)
    }
}
