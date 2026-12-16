import Observation

/// The navigation state of the shell: one stack per tab, the selected tab and
/// the card filter of Inventory (N-01 to N-10).
///
/// Every cross-tab move goes through it (ARCHITECTURE §6), so a test can check
/// where a tap leads without a view.
@MainActor
@Observable
public final class AppRouter {
    /// The selected tab; Home at the start.
    public private(set) var tab: RootTab = .home
    /// The stack of the Home tab.
    public var homePath: [AppRoute] = []
    /// The stack of the Inventory tab.
    public var inventoryPath: [AppRoute] = []
    /// The stack of the Recipes tab.
    public var recipesPath: [AppRoute] = []
    /// The card filter of S-04 while one is set (R-04-4).
    public private(set) var inventoryFilter: InventoryFilter?

    public init() {}

    /// Selects a tab. Tapping the tab that is open returns to its root
    /// (N-01); another tab clears the Inventory card filter (R-04-4).
    public func select(_ tab: RootTab) {
        guard tab != self.tab else {
            popToRoot(tab)
            return
        }
        self.tab = tab
        inventoryFilter = nil
    }

    /// Empties the stack of one tab.
    public func popToRoot(_ tab: RootTab) {
        switch tab {
        case .home: homePath = []
        case .inventory: inventoryPath = []
        case .recipes: recipesPath = []
        }
    }

    /// N-07: the banner of S-02 pushes S-12 on Home.
    public func openUseFirst() {
        tab = .home
        push(.useFirst, on: .home)
    }

    /// N-07: the heart of S-02 pushes S-05 in saved mode on Home.
    public func openSavedRecipes() {
        tab = .home
        push(.savedRecipes, on: .home)
    }

    /// N-02: the gear of S-02 pushes S-13 on Home.
    public func openSettings() {
        tab = .home
        push(.settings, on: .home)
    }

    /// N-07: a card of S-02 switches to Inventory and sets its filter.
    public func openInventory(_ filter: InventoryFilter) {
        select(.inventory)
        inventoryFilter = filter
    }

    /// The button that clears the card filter (R-04-4).
    public func clearInventoryFilter() {
        inventoryFilter = nil
    }

    /// N-05: `Cook next` switches to Recipes and pushes S-06.
    public func openRecipe(id: String) {
        tab = .recipes
        push(.recipe(id: id), on: .recipes)
    }

    /// N-05: `Cooking now` switches to Recipes and pushes S-07.
    public func openCooking() {
        tab = .recipes
        push(.cooking, on: .recipes)
    }

    /// N-09: a tap on the daily reminder shows S-12 when the alert set holds
    /// at least one row, and Home otherwise (D-X-91).
    public func openReminder(hasAlertRows: Bool) {
        tab = .home
        if hasAlertRows {
            push(.useFirst, on: .home)
        } else {
            homePath = []
        }
    }

    /// Adds a route once; a route already on top is not pushed twice.
    private func push(_ route: AppRoute, on tab: RootTab) {
        var path = path(of: tab)
        if path.last != route { path.append(route) }
        setPath(path, on: tab)
    }

    private func path(of tab: RootTab) -> [AppRoute] {
        switch tab {
        case .home: homePath
        case .inventory: inventoryPath
        case .recipes: recipesPath
        }
    }

    private func setPath(_ path: [AppRoute], on tab: RootTab) {
        switch tab {
        case .home: homePath = path
        case .inventory: inventoryPath = path
        case .recipes: recipesPath = path
        }
    }
}
