#if DEBUG
import Foundation
import Testing
import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import FoodSafeServices
@testable import FoodSafe

@Suite("Debug launch wiring, ARCHITECTURE §7")
@MainActor
struct DebugLaunchTests {
    @Test("the launch arguments choose the mode and the kitchen")
    func arguments() {
        #expect(!DebugLaunch(arguments: []).isUITest)
        #expect(DebugLaunch(arguments: ["-FoodSafeUITest"]).kitchen == "empty")
        #expect(DebugLaunch(arguments: ["-FoodSafeUITest", "-FoodSafeKitchen", "K2"]).kitchen == "K2")
        // A name without a value is the default, never a crash.
        #expect(DebugLaunch(arguments: ["-FoodSafeKitchen"]).kitchen == "empty")
    }

    @Test("the fixture gives each kitchen its rows")
    func kitchenRows() throws {
        #expect(try DebugKitchen.rows(named: "K2").count == 8)
        #expect(try DebugKitchen.rows(named: "empty").isEmpty)
        // K4 is named by the card but absent from the fixture today.
        #expect(try DebugKitchen.rows(named: "K4").isEmpty)
    }

    @Test("the in-memory store holds K2 and starts past the first run")
    func debugStore() throws {
        let clock = FakeClock()
        let folder = URL.temporaryDirectory.appending(path: "DebugLaunchTests-\(UUID().uuidString)")
        let log = EventLogStore(folder: folder, clock: { 0 })
        let content = try CompositionRoot.loadContent(from: .main)

        let store = try CompositionRoot.openDebugStore(
            content: content,
            kitchen: "K2",
            clock: clock,
            log: log
        )

        #expect(try store.stock().count == 8)
        let settings = try store.settings()
        #expect(settings.welcomeDone)
        #expect(settings.starterDone)
    }
}
#endif
