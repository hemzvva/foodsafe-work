import Testing
import FoodSafeCore
import FoodSafeData
import FoodSafeFeatures

@Suite("S-02 Home, A-02")
@MainActor
struct HomeModelTests {
    @Test("A-02-1 K2: the banner reads 3 items and names three")
    func bannerOfK2() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        let banner = try #require(fixture.model.banner)
        #expect(banner.countText == "3 items need attention")
        #expect(banner.namesText == "Ground Beef, Spinach, Mozzarella Cheese")
    }

    @Test("A-02-2 K1: four items, three names and 1 more")
    func bannerOfK1() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K1")
        let banner = try #require(fixture.model.banner)
        #expect(banner.countText == "4 items need attention")
        #expect(banner.namesText == "Ground Beef, Spinach, Mozzarella Cheese and 1 more")
    }

    @Test("A-02-3 K6: no banner, the calm card, three quiet cards at 0")
    func calmOfK6() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K6")
        #expect(fixture.model.banner == nil)
        #expect(fixture.model.isCalm)
        #expect(fixture.model.cards.map(\.countText) == ["0 items", "0 items", "0 items"])
        #expect(fixture.model.cards.allSatisfy { !$0.isButton })
    }

    @Test("A-02-4 an empty kitchen shows E-01 and nothing else")
    func emptyKitchen() throws {
        let fixture = try HomeTestSupport.make()
        #expect(fixture.model.isEmpty)
        #expect(fixture.model.banner == nil)
        #expect(fixture.model.cards.isEmpty)
        #expect(fixture.model.cookNext == nil)
        #expect(!fixture.model.isCalm)
    }

    @Test("A-02-5 cook next of K5, K6 and K1")
    func cookNext() throws {
        let k5 = try HomeTestSupport.make(kitchen: "K5")
        let cook5 = try #require(k5.model.cookNext)
        #expect(cook5.title == "Tomato Pasta")
        #expect(cook5.metaText == "15 min · 3 servings")
        #expect(cook5.line == "All ingredients available")

        let k6 = try HomeTestSupport.make(kitchen: "K6")
        let cook6 = try #require(k6.model.cookNext)
        #expect(cook6.title == "Lentil Soup")
        #expect(cook6.metaText == "40 min · 4 servings")
        #expect(cook6.line == "Swap: chicken breast → lentils")

        let k1 = try HomeTestSupport.make(kitchen: "K1")
        #expect(k1.model.cookNext == nil)
    }

    @Test("A-02-6 K5 with Tomatoes at 2 days: one alert and Uses your tomatoes")
    func usesYourTomatoes() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K5")
        let tomatoes = try #require(try fixture.store.stock().first { $0.row.ingredientId == "tomato" })
        _ = try fixture.store.update(id: tomatoes.id, RowDraft(
            ingredientId: "tomato",
            name: tomatoes.row.name,
            quantity: tomatoes.row.quantity,
            unit: tomatoes.row.unit,
            zone: tomatoes.row.zone,
            expiry: try KitchenFixture.day("2026-04-20"),
            isEstimate: false,
            notes: ""
        ))
        fixture.model.refresh()

        let banner = try #require(fixture.model.banner)
        #expect(banner.countText == "1 item needs attention")
        #expect(banner.namesText == "Tomatoes")
        #expect(fixture.model.cookNext?.line == "Uses your tomatoes")
    }

    @Test("A-02-7 the Low Stock card is a button and sets the Inventory filter")
    func lowStockCard() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        let low = try #require(fixture.model.cards.first { $0.kind == .low })
        #expect(low.isButton)

        fixture.model.openCard(low)

        #expect(fixture.router.tab == .inventory)
        #expect(fixture.router.inventoryFilter == .low)
        let rows = try fixture.store.stock().map(\.row)
        let order = StockRules.sorted(rows, today: fixture.clock.today())
            .filter { StockRules.state(quantity: $0.quantity, startingQuantity: $0.startingQuantity) == .lowStock }
            .map(\.name)
        #expect(order == ["Chicken Breast", "Eggs", "Pasta", "Olive Oil"])
    }

    @Test("A-02-8 the counts of K2 and K1")
    func cardCounts() throws {
        let k2 = try HomeTestSupport.make(kitchen: "K2")
        #expect(k2.model.cards.map(\.countText) == ["2 items", "4 items", "2 items"])

        let k1 = try HomeTestSupport.make(kitchen: "K1")
        #expect(k1.model.cards.map(\.countText) == ["2 items", "0 items", "0 items"])
        let first = try #require(k1.model.cards.first)
        #expect(first.isButton)
        #expect(k1.model.cards.dropFirst().allSatisfy { !$0.isButton })
    }

    @Test("A-02-9 the day change recomputes the banner and the card")
    func dayChange() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        #expect(fixture.model.banner?.countText == "3 items need attention")
        #expect(fixture.model.cards.first?.countText == "2 items")

        fixture.clock.set(now: 1_776_556_800, today: try KitchenFixture.day("2026-04-19"))
        fixture.model.refresh()

        #expect(fixture.model.banner?.countText == "4 items need attention")
        #expect(fixture.model.cards.first?.countText == "3 items")
    }

    @Test("A-02-10 the cooking card: Step 2 of 7 and 03:42 left")
    func cookingNow() throws {
        let content = try FeatureSupport.content()
        let store = try FeatureSupport.store(content: content)
        let clock = FeatureSupport.clock()
        let start = clock.now()
        try store.startSession(recipeId: "tomato-pasta", servings: 3, swaps: [:], now: start)
        _ = try store.startTimer(step: 2, seconds: 480, now: start)
        try store.setStep(2, now: start)
        clock.set(now: start + 258)
        let model = HomeModel(content: content, store: store, clock: clock, router: AppRouter())
        model.refresh()

        let cooking = try #require(model.cookingNow)
        #expect(cooking.title == "Tomato Pasta")
        #expect(cooking.stepText == "Step 2 of 7")
        #expect(cooking.timerText == "03:42 left")

        // The one-second tick reads the clock again.
        clock.set(now: start + 259)
        model.tick()
        #expect(model.cookingNow?.timerText == "03:41 left")

        try store.endSession()
        model.refresh()
        #expect(model.cookingNow == nil)
    }

    @Test("A-02-11 the header, the banner and the plus lead where N-05 and N-07 say")
    func routing() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        fixture.model.openSaved()
        #expect(fixture.router.tab == .home)
        #expect(fixture.router.homePath == [.savedRecipes])

        fixture.model.openSettings()
        #expect(fixture.router.homePath == [.savedRecipes, .settings])

        fixture.model.openBanner()
        #expect(fixture.router.homePath == [.savedRecipes, .settings, .useFirst])

        fixture.model.presentAdd()
        #expect(fixture.model.isAddPresented)
    }

    @Test("D-X-85 a card with a count of zero is not a button")
    func zeroCardsAreQuiet() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K6")
        for card in fixture.model.cards {
            #expect(card.count == 0)
            #expect(!card.isButton)
        }
    }

    @Test("M-05 the attention dot shows only for an alert new since the last visit")
    func attentionPulse() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K6")
        fixture.model.appeared()
        #expect(!fixture.model.hasNewAlert)

        try KitchenFixture.add(
            fixture.store,
            ingredient: "tomato",
            quantity: 500,
            unit: .g,
            expiry: fixture.clock.today(),
            content: fixture.content
        )
        fixture.model.appeared()
        #expect(fixture.model.hasNewAlert)

        fixture.model.appeared()
        #expect(!fixture.model.hasNewAlert)
    }

    @Test("R-02-7 a removal in the store shows after the next refresh")
    func followsTheStore() throws {
        let fixture = try HomeTestSupport.make(kitchen: "K2")
        #expect(fixture.model.cards.first?.countText == "2 items")
        let spinach = try #require(try fixture.store.stock().first { $0.row.ingredientId == "spinach" })
        _ = try fixture.store.remove(
            id: spinach.id,
            kind: .usedUp,
            at: KitchenFixture.epoch("2026-04-18T00:00:00Z"),
            today: fixture.clock.today()
        )

        fixture.model.refresh()

        #expect(fixture.model.cards.first?.countText == "1 item")
        #expect(fixture.model.banner?.countText == "2 items need attention")
    }
}
