import Testing
import FoodSafeFeatures

@Suite("N-08 launch route")
struct LaunchRouteTests {
    @Test("every case of N-08")
    func everyCase() {
        // A fresh install: S-01.
        #expect(LaunchRoute.decide(welcomeDone: false, starterDone: false) == .welcome)
        // Welcome passed, starter not answered: S-14, never S-01 again.
        #expect(LaunchRoute.decide(welcomeDone: true, starterDone: false) == .starter)
        // Both answered: the tabs.
        #expect(LaunchRoute.decide(welcomeDone: true, starterDone: true) == .tabs)
        // The content cannot be read: S-18 in its recipe variant.
        #expect(
            LaunchRoute.decide(contentFailed: true, welcomeDone: true, starterDone: true)
                == .dataProblem(.recipe)
        )
        // The store cannot be opened: S-18 in its store variant.
        #expect(
            LaunchRoute.decide(storeFailed: true, welcomeDone: true, starterDone: true)
                == .dataProblem(.store)
        )
        // Both failed: the store variant wins (R-18-1).
        #expect(
            LaunchRoute.decide(contentFailed: true, storeFailed: true, welcomeDone: false, starterDone: false)
                == .dataProblem(.store)
        )
    }
}
