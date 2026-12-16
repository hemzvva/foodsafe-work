import Foundation
import SwiftData
import Testing
import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import FoodSafeFeatures
import FoodSafeServices
@testable import FoodSafe

/// One launch with fakes: the clock of the specs, a recording sink, a digest
/// that records its plan, and a store opener whose failures the test sets.
@MainActor
final class LaunchHarness {
    let clock = FakeClock()
    let sink = FakeEventSink()
    let digest = FakeDigestService(permission: .authorized)
    let runner = FakeAlarmRunner()
    let diagnostics = FakeDiagnosticsSource { _ in }

    /// When set, the content loader throws this error.
    var contentFailure: ContentError?
    /// When true, the store's container cannot be made.
    var storeFailure = false
    /// The store of the last successful open.
    private(set) var store: KitchenStore?

    var contentLines: [String] = []

    func router() -> LaunchRouter {
        LaunchRouter(environment: LaunchEnvironment(
            clock: clock,
            sink: sink,
            logLines: { [lines = contentLines] in lines },
            digest: digest,
            calendar: DayCalendar(),
            diagnosticsSource: diagnostics,
            contentLoader: { [failure = contentFailure] () throws(ContentError) -> ContentBundle in
                if let failure { throw failure }
                return try CompositionRoot.loadContent(from: .main)
            },
            storeOpener: { [weak self] content in
                guard let self else { throw StoreError.cannotOpen(domain: "test", code: 1) }
                let sink = self.sink
                if storeFailure {
                    return try KitchenStore.open(
                        content: content,
                        sink: { code, detail in Task { await sink.record(code, detail) } },
                        makeContainer: { throw NSError(domain: "LaunchTests", code: 7) }
                    )
                }
                // The in-memory store plays the part of the disk: a second
                // launch finds what the first one wrote.
                if let store { return store }
                let opened = try KitchenStore.open(
                    content: content,
                    sink: { code, detail in Task { await sink.record(code, detail) } },
                    makeId: { UUID().uuidString.lowercased() },
                    makeContainer: {
                        try ModelContainer(
                            for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                            migrationPlan: FoodSafeMigrationPlan.self,
                            configurations: ModelConfiguration(
                                "LaunchTests",
                                isStoredInMemoryOnly: true,
                                groupContainer: .none
                            )
                        )
                    }
                )
                store = opened
                return opened
            },
            makeAlarmRunner: { [runner] _, _ in runner },
            timeText: { _ in "6:00 PM" },
            openSettings: {}
        ))
    }
}

@Suite("LaunchRouter, N-08 and the launch events")
@MainActor
struct LaunchRouterTests {
    @Test("a fresh install shows S-01")
    func freshInstall() async {
        let harness = LaunchHarness()
        let router = harness.router()
        await router.launch()
        #expect(router.surface == .welcome)
        #expect(harness.diagnostics.startCount == 1)
    }

    @Test("welcome passed shows S-14")
    func welcomePassed() async throws {
        let harness = LaunchHarness()
        let router = harness.router()
        await router.launch()
        try #require(harness.store).setWelcomeDone()

        await router.launch()

        #expect(router.surface == .starter)
    }

    @Test("both answered shows the tabs on Home")
    func bothAnswered() async throws {
        let harness = LaunchHarness()
        let router = harness.router()
        await router.launch()
        let store = try #require(harness.store)
        try store.setWelcomeDone()
        try store.applyStarter([], today: harness.clock.today(), at: 0)

        await router.launch()

        #expect(router.surface == .tabs)
        #expect(router.tabs.tab == .home)
    }

    @Test("a store that does not open shows S-18 in its store variant")
    func storeFailure() async {
        let harness = LaunchHarness()
        harness.storeFailure = true
        let router = harness.router()

        await router.launch()

        #expect(router.surface == .dataProblem(.store))
        let events = await harness.sink.events
        #expect(events.contains { $0.code == .storeOpenFail })
    }

    @Test("content that fails shows S-18 in its recipe variant and writes the event")
    func contentFailure() async {
        let harness = LaunchHarness()
        harness.contentFailure = .badRecipe("content/recipe")
        let router = harness.router()

        await router.launch()

        #expect(router.surface == .dataProblem(.recipe))
        let events = await harness.sink.events
        #expect(events.contains { $0.code == .contentLoadFail && $0.detail == "badRecipe" })
    }

    @Test("Try again after the store is fixed routes by N-08")
    func retryWorks() async throws {
        let harness = LaunchHarness()
        harness.storeFailure = true
        let router = harness.router()
        await router.launch()
        let problem = try #require(router.problem)

        harness.storeFailure = false
        await problem.tryAgain()

        #expect(router.surface == .welcome)
        #expect(!problem.retryFailed)
    }

    @Test("Try again that fails keeps S-18 and shows Still")
    func retryFails() async throws {
        let harness = LaunchHarness()
        harness.storeFailure = true
        let router = harness.router()
        await router.launch()
        let problem = try #require(router.problem)

        await problem.tryAgain()

        #expect(router.surface == .dataProblem(.store))
        #expect(problem.retryFailed)
        #expect(router.problem === problem)
    }

    @Test("app.launch is written once, at the first active scene")
    func appLaunchOnce() async {
        let harness = LaunchHarness()
        let router = harness.router()

        await router.sceneBecameActive()
        await router.sceneBecameActive()

        let events = await harness.sink.events
        #expect(events.filter { $0.code == .appLaunch }.count == 1)
    }

    @Test("the active scene remakes the daily reminder from the stored settings")
    func sceneMakesDigest() async throws {
        let harness = LaunchHarness()
        let router = harness.router()
        await router.launch()
        let store = try #require(harness.store)
        try store.setReminder(enabled: true, minute: 1000)

        await router.sceneBecameActive()

        let calls = await harness.digest.calls
        guard case let .replace(inputs)? = calls.last else {
            Issue.record("no replace call")
            return
        }
        #expect(inputs.enabled)
        #expect(inputs.reminderMinute == 1000)
    }
}
