import Testing
import FoodSafeCore
import FoodSafeData
import FoodSafeFakes
import FoodSafeFeatures

@Suite("S-14 Starter picker, A-14")
@MainActor
struct StarterModelTests {
    @Test("A-14-1 the sections and tiles of C1")
    func sectionsAndTiles() throws {
        let model = try makeModel(store: FeatureSupport.store())
        #expect(model.sections.map(\.title) == ["Vegetables", "Grains", "Proteins", "Others"])
        #expect(model.sections.map { $0.tiles.map(\.ingredient.name) } == [
            ["Carrots", "Garlic", "Onion", "Potatoes", "Spinach", "Tomatoes"],
            ["Pasta", "Rice"],
            ["Chicken Breast", "Eggs"],
            ["Olive Oil", "Pepper", "Salt"],
        ])
        #expect(model.sections.flatMap(\.tiles).count == 13)
        #expect(!model.sections.contains { $0.category == .fruits || $0.category == .dairy })
    }

    @Test("A-14-2 two picks become two starter rows")
    func addTwo() async throws {
        let store = try FeatureSupport.store()
        let model = try makeModel(store: store)
        model.toggle("spinach")
        model.toggle("egg")
        #expect(model.addTitle == Copy.s14.addMany(2))

        await model.add()

        #expect(model.errorText == nil)
        let rows = try store.stock().map(\.row)
        #expect(rows.count == 2)
        let spinach = try #require(rows.first { $0.ingredientId == "spinach" })
        #expect(spinach.quantity == 250)
        #expect(spinach.unit == .g)
        #expect(spinach.zone == .fridge)
        #expect(spinach.expiry.iso == "2026-04-23")
        #expect(spinach.isEstimate)
        let eggs = try #require(rows.first { $0.ingredientId == "egg" })
        #expect(eggs.quantity == 6)
        #expect(eggs.unit == .pcs)
        #expect(eggs.zone == .fridge)
        #expect(eggs.expiry.iso == "2026-05-16")
        #expect(eggs.isEstimate)
        #expect(try store.settings().starterDone)
    }

    @Test("A-14-3 nothing selected: Add is off and Skip writes no row")
    func skip() async throws {
        let store = try FeatureSupport.store()
        let model = try makeModel(store: store)
        #expect(model.selectedCount == 0)
        #expect(model.addTitle == Copy.s14.addToKitchen)

        await model.skip()

        #expect(try store.stock().isEmpty)
        #expect(try store.settings().starterDone)
    }

    @Test("A-14-4 the reminder switch: not determined asks once")
    func reminderAsks() async throws {
        let store = try FeatureSupport.store()
        let digest = FakeDigestService(permission: .notDetermined, requestedAnswer: .authorized)
        let model = try makeModel(store: store, digest: digest)

        await model.setReminder(true)

        let calls = await digest.calls
        #expect(calls.filter { $0 == .authorization }.count == 1)
        #expect(calls.filter { $0 == .requestAuthorization }.count == 1)
        #expect(model.reminderEnabled)
        #expect(model.reminderNote == nil)
        let settings = try store.settings()
        #expect(settings.reminderEnabled)
        #expect(settings.reminderMinute == Policy.defaultReminderMinute)
    }

    @Test("A-14-4 authorized keeps the switch on and stores it")
    func reminderAuthorized() async throws {
        let store = try FeatureSupport.store()
        let digest = FakeDigestService(permission: .authorized)
        let model = try makeModel(store: store, digest: digest)

        await model.setReminder(true)

        let calls = await digest.calls
        #expect(calls == [.authorization])
        #expect(model.reminderEnabled)
        #expect(try store.settings().reminderEnabled)
    }

    @Test("A-14-4 denied returns the switch and shows E-09")
    func reminderDenied() async throws {
        let store = try FeatureSupport.store()
        let digest = FakeDigestService(permission: .denied)
        let model = try makeModel(store: store, digest: digest)

        await model.setReminder(true)

        #expect(!model.reminderEnabled)
        #expect(model.reminderNote == Copy.notificationsOff)
        #expect(!(try store.settings().reminderEnabled))
    }

    @Test("A-14-5 after Add or Skip a new launch is Home")
    func nextLaunch() async throws {
        let store = try FeatureSupport.store()
        try store.setWelcomeDone()
        let model = try makeModel(store: store)
        model.toggle("salt")
        await model.add()

        let settings = try store.settings()
        #expect(LaunchRoute.decide(welcomeDone: settings.welcomeDone, starterDone: settings.starterDone) == .tabs)
    }

    @Test("A-14-6 a failed write keeps the selection and can be tried again")
    func failedWrite() async throws {
        let commit = CommitBox()
        let store = try FeatureSupport.store(commit: commit)
        let model = try makeModel(store: store)
        model.toggle("spinach")
        commit.fails = true

        await model.add()

        #expect(model.errorText == Copy.saveFailed)
        #expect(try store.stock().isEmpty)
        #expect(model.selectedCount == 1)

        commit.fails = false
        await model.add()

        #expect(model.errorText == nil)
        #expect(try store.stock().count == 1)
    }

    @Test("R-14-4 the reminder's plan is made after the rows are added")
    func digestAfterAdd() async throws {
        let store = try FeatureSupport.store()
        let digest = FakeDigestService(permission: .authorized)
        let model = try makeModel(store: store, digest: digest)
        await model.setReminder(true)

        model.toggle("egg")
        await model.add()

        let calls = await digest.calls
        guard case let .replace(inputs)? = calls.last else {
            Issue.record("no replace call")
            return
        }
        #expect(inputs.enabled)
        #expect(inputs.rows.count == 1)
        #expect(inputs.rows.first?.name == "Eggs")
        #expect(inputs.reminderMinute == Policy.defaultReminderMinute)
    }

    @Test("A-14-7 every tile can be selected")
    func allTiles() throws {
        let model = try makeModel(store: FeatureSupport.store())
        let ids = model.sections.flatMap { $0.tiles.map(\.ingredient.id) }
        #expect(ids.count == 13)
        for id in ids { model.toggle(id) }
        #expect(model.selectedCount == 13)
        #expect(model.addTitle == Copy.s14.addMany(13))
    }

    // MARK: - Helpers

    private func makeModel(
        store: KitchenStore,
        digest: FakeDigestService = FakeDigestService(),
        finished: Flag = Flag()
    ) throws -> StarterModel {
        StarterModel(
            content: try FeatureSupport.content(),
            store: store,
            digest: digest,
            clock: FeatureSupport.clock(),
            calendar: FeatureSupport.calendar(),
            timeText: { _ in "6:00 PM" },
            openSettings: {},
            onFinished: { finished.value = true }
        )
    }
}

/// A main-actor flag that a model's closure sets.
@MainActor
final class Flag {
    var value = false
}
