import Testing
import FoodSafeFeatures

@Suite("AppRouter, N-01 to N-09")
@MainActor
struct AppRouterTests {
    @Test("N-01 tapping the open tab returns to its root")
    func tabReTap() {
        let router = AppRouter()
        router.openSettings()
        #expect(router.homePath == [.settings])
        router.select(.home)
        #expect(router.homePath.isEmpty)
        #expect(router.tab == .home)
    }

    @Test("N-02 the gear pushes Settings on Home")
    func settings() {
        let router = AppRouter()
        router.openSettings()
        #expect(router.tab == .home)
        #expect(router.homePath == [.settings])
    }

    @Test("N-05 Cook next and Cooking now switch to Recipes and push")
    func cookingFlow() {
        let router = AppRouter()
        router.openRecipe(id: "tomato-pasta")
        #expect(router.tab == .recipes)
        #expect(router.recipesPath == [.recipe(id: "tomato-pasta")])
        router.openCooking()
        #expect(router.recipesPath == [.recipe(id: "tomato-pasta"), .cooking])
    }

    @Test("N-07 the banner, the heart and the cards of Home")
    func homeMoves() {
        let router = AppRouter()
        router.openUseFirst()
        #expect(router.homePath == [.useFirst])
        router.openSavedRecipes()
        #expect(router.homePath == [.useFirst, .savedRecipes])

        router.openInventory(.low)
        #expect(router.tab == .inventory)
        #expect(router.inventoryFilter == .low)
        // R-04-4: another tab clears the card filter.
        router.select(.home)
        #expect(router.inventoryFilter == nil)
    }

    @Test("N-09 the daily reminder opens Use First with alerts, Home otherwise")
    func reminder() {
        let router = AppRouter()
        router.openReminder(hasAlertRows: true)
        #expect(router.tab == .home)
        #expect(router.homePath == [.useFirst])

        router.openReminder(hasAlertRows: false)
        #expect(router.homePath.isEmpty)
        #expect(router.tab == .home)
    }

    @Test("the filter has its own clear")
    func clearFilter() {
        let router = AppRouter()
        router.openInventory(.expiring)
        router.clearInventoryFilter()
        #expect(router.inventoryFilter == nil)
    }
}
