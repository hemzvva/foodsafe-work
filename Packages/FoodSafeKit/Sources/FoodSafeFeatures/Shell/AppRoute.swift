/// One tab of the three-tab shell (N-01, D-X-77), in the order they appear.
public enum RootTab: String, Sendable, CaseIterable, Hashable {
    case home
    case inventory
    case recipes
}

/// One card filter of S-04, set by a card of S-02 (N-07, R-04-4).
public enum InventoryFilter: String, Sendable, Hashable, CaseIterable {
    case expiring
    case low
    case almost
}

/// One pushed surface of a tab's stack (ARCHITECTURE §6).
///
/// A route is a value, so a test can ask what a tap leads to without a view.
public enum AppRoute: Hashable, Sendable {
    /// S-12 Use First, pushed on Home (N-07, N-09).
    case useFirst
    /// S-13 Settings, pushed on Home (N-02).
    case settings
    /// S-05 in saved mode, pushed on Home (N-07).
    case savedRecipes
    /// S-06 Recipe, pushed on Recipes (N-05).
    case recipe(id: String)
    /// S-07 Cooking, pushed on Recipes (N-05).
    case cooking
    /// S-19 Report a problem, pushed on Home from S-13.
    case reportProblem
}

extension AppRoute {
    /// The surface's own title, as the placeholder shows it before the
    /// surface's card fills it.
    public var title: String {
        switch self {
        case .useFirst: Copy.s12.title
        case .settings: Copy.s13.title
        case .savedRecipes: Copy.s05.savedTitle
        case .recipe: Copy.shell.recipe
        case .cooking: Copy.s07.title
        case .reportProblem: Copy.s19.title
        }
    }
}
