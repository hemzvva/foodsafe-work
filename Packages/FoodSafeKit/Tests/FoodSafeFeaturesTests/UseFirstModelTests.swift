import Testing
import FoodSafeCore
import FoodSafeData
import FoodSafeFeatures

@Suite("S-12 Use First, A-12")
@MainActor
struct UseFirstModelTests {
    @Test("A-12-1 K2: the first three lines of the alert set")
    func firstThreeOfK2() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        let rows = fixture.model.useFirst.rows
        #expect(rows.count == 3)
        #expect(rows.map(\.row.name) == ["Ground Beef", "Spinach", "Mozzarella Cheese"])
        #expect(rows.map(\.detailText) == ["Expires in 1 day", "Expires in 1 day", "Expires in 2 days"])
    }

    @Test("A-12-2 K1: four rows and a header of 4")
    func fourOfK1() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K1")
        let useFirst = fixture.model.useFirst
        #expect(useFirst.rows.count == 4)
        #expect(useFirst.rows.map(\.row.name) == ["Ground Beef", "Spinach", "Mozzarella Cheese", "Tomatoes"])
        #expect(useFirst.rows.map(\.detailText) == ["Expires in 1 day", "Expires in 1 day", "Expires in 2 days", "Expires in 2 days"])
        #expect(useFirst.headerText == "4 items need attention")
    }

    @Test("A-12-3 K2, the check of Spinach: the row leaves and Undo brings it back")
    func checkSpinach() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        let useFirst = fixture.model.useFirst
        let spinach = try #require(useFirst.rows.first { $0.row.name == "Spinach" })

        useFirst.markUsed(spinach.row)

        #expect(useFirst.rows.count == 2)
        #expect(useFirst.headerText == "2 items need attention")
        let undo = try #require(useFirst.undo)
        #expect(undo.message == "Used up: Spinach")
        let events = try fixture.store.outcomes(inMonthOf: fixture.clock.today())
        #expect(events.count == 1)
        #expect(events.first?.outcome == .used)
        #expect(events.first?.daysLeftAtEvent == 1)

        useFirst.undoRemoval()

        #expect(useFirst.rows.count == 3)
        #expect(useFirst.undo == nil)
        #expect(try fixture.store.outcomes(inMonthOf: fixture.clock.today()).isEmpty)
        #expect(try fixture.store.stock().count == 8)
    }

    @Test("A-12-4 the last row removed: All clear and the Undo bar stays")
    func lastRow() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K6")
        try KitchenFixture.add(
            fixture.store,
            ingredient: "tomato",
            quantity: 500,
            unit: .g,
            expiry: fixture.clock.today(),
            content: fixture.content
        )
        let useFirst = fixture.model.useFirst
        useFirst.refresh()
        let only = try #require(useFirst.rows.first)

        useFirst.markUsed(only.row)

        #expect(useFirst.rows.isEmpty)
        #expect(useFirst.headerText == "0 items need attention")
        #expect(useFirst.undo != nil)
    }

    @Test("A-12-5 a row two days past its date is first and counts in neither number")
    func expiredRow() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        try KitchenFixture.add(
            fixture.store,
            ingredient: "basil",
            quantity: 20,
            unit: .g,
            expiry: try KitchenFixture.day("2026-04-16"),
            content: fixture.content
        )
        let useFirst = fixture.model.useFirst
        useFirst.refresh()
        let first = try #require(useFirst.rows.first)
        #expect(first.row.name == "Basil")
        #expect(first.detailText == "Expired 2 days ago")

        useFirst.markUsed(first.row)

        let tally = Outcomes.tally(
            try fixture.store.outcomes(inMonthOf: fixture.clock.today()),
            today: fixture.clock.today()
        )
        #expect(tally.usedInTime == 0)
        #expect(tally.thrownAway == 0)
    }

    @Test("A-12-6 an estimate of one day reads Expires in ~1 day")
    func estimate() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K6")
        try KitchenFixture.add(
            fixture.store,
            ingredient: "tomato",
            quantity: 500,
            unit: .g,
            expiry: try KitchenFixture.day("2026-04-19"),
            isEstimate: true,
            content: fixture.content
        )
        let useFirst = fixture.model.useFirst
        useFirst.refresh()
        let row = try #require(useFirst.rows.first { $0.row.ingredientId == "tomato" })
        #expect(row.detailText == "Expires in ~1 day")
    }

    @Test("A-12-7 Find recipes opens Recipes and S-12 stays on the Home stack")
    func findRecipes() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        fixture.model.openBanner()
        #expect(fixture.router.homePath == [.useFirst])

        fixture.model.useFirst.findRecipes()

        #expect(fixture.router.tab == .recipes)
        fixture.router.select(.home)
        #expect(fixture.router.homePath == [.useFirst])
    }

    @Test("R-00-5 the bar goes after six seconds, but not while VoiceOver holds it")
    func undoTime() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        let useFirst = fixture.model.useFirst
        let row = try #require(useFirst.rows.first)
        useFirst.markUsed(row.row)
        let start = fixture.clock.now()

        useFirst.sweep(now: start + 5)
        #expect(useFirst.undo != nil)

        useFirst.keepsUndoForVoiceOver = true
        useFirst.sweep(now: start + 60)
        #expect(useFirst.undo != nil)

        useFirst.keepsUndoForVoiceOver = false
        useFirst.sweep(now: start + 60)
        #expect(useFirst.undo == nil)
    }

    @Test("R-00-8 a failed removal keeps the row and says E-06")
    func failedRemoval() throws {
        let box = CommitBox()
        let fixture = try HomeTestSupport.make(kitchen: "K2", commit: box)
        let useFirst = fixture.model.useFirst
        let row = try #require(useFirst.rows.first)
        box.fails = true

        useFirst.markUsed(row.row)

        #expect(useFirst.errorText == Copy.saveFailed)
        #expect(useFirst.rows.count == 3)
        #expect(useFirst.undo == nil)
        #expect(try fixture.store.stock().count == 8)
    }
}
