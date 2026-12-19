import Testing
import FoodSafeCore
import FoodSafeData
import FoodSafeFeatures

@Suite("S-17 This month, A-17")
@MainActor
struct ThisMonthTests {
    /// Removes one row as an outcome, the way S-03 and S-12 do.
    private func remove(
        _ fixture: HomeFixture,
        ingredient: String,
        expiry: String,
        kind: RemovalKind,
        on day: String
    ) throws {
        let today = try KitchenFixture.day(day)
        try KitchenFixture.add(
            fixture.store,
            ingredient: ingredient,
            quantity: 10,
            unit: .g,
            expiry: try KitchenFixture.day(expiry),
            content: fixture.content
        )
        let row = try #require(try fixture.store.stock().first { $0.row.ingredientId == ingredient })
        _ = try fixture.store.remove(
            id: row.id,
            kind: kind,
            at: KitchenFixture.epoch("\(day)T00:00:00Z"),
            today: today
        )
    }

    @Test("A-17-1 four April events: used 2, thrown 1, no note")
    func aprilEvents() throws {
        let fixture = try HomeTestSupport.make()
        try remove(fixture, ingredient: "tomato", expiry: "2026-04-18", kind: .usedUp, on: "2026-04-18")
        try remove(fixture, ingredient: "egg", expiry: "2026-04-19", kind: .usedUp, on: "2026-04-18")
        try remove(fixture, ingredient: "spinach", expiry: "2026-04-17", kind: .usedUp, on: "2026-04-18")
        try remove(fixture, ingredient: "pasta", expiry: "2026-04-25", kind: .thrownAway, on: "2026-04-18")

        fixture.model.refresh()

        let tally = try #require(fixture.model.month)
        #expect(tally.usedInTime == 2)
        #expect(tally.thrownAway == 1)
        #expect(fixture.model.monthNote == nil)
    }

    @Test("A-17-2 only used events in time: the note shows")
    func noteShows() throws {
        let fixture = try HomeTestSupport.make()
        try remove(fixture, ingredient: "tomato", expiry: "2026-04-18", kind: .usedUp, on: "2026-04-18")
        try remove(fixture, ingredient: "egg", expiry: "2026-04-23", kind: .usedUp, on: "2026-04-18")

        fixture.model.refresh()

        let tally = try #require(fixture.model.month)
        #expect(tally.usedInTime == 2)
        #expect(tally.thrownAway == 0)
        #expect(fixture.model.monthNote == Copy.s17.note)
    }

    @Test("A-17-3 no event, or only an expired used event: no card")
    func noCard() throws {
        let fixture = try HomeTestSupport.make()
        #expect(fixture.model.month == nil)

        try remove(fixture, ingredient: "spinach", expiry: "2026-04-17", kind: .usedUp, on: "2026-04-18")
        fixture.model.refresh()
        #expect(fixture.model.month == nil)
    }

    @Test("A-17-4 the month of an outcome is its stored day, not the day of the read")
    func monthBoundary() throws {
        let fixture = try HomeTestSupport.make()
        try remove(fixture, ingredient: "tomato", expiry: "2026-05-02", kind: .usedUp, on: "2026-04-30")
        try remove(fixture, ingredient: "egg", expiry: "2026-05-03", kind: .usedUp, on: "2026-05-01")

        fixture.model.refresh()

        let april = try #require(fixture.model.month)
        #expect(april.usedInTime == 1)

        let may = Outcomes.tally(
            try fixture.store.outcomes(inMonthOf: try KitchenFixture.day("2026-05-10")),
            today: try KitchenFixture.day("2026-05-10")
        )
        #expect(may.usedInTime == 1)
    }
}
