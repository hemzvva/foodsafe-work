import SwiftUI

/// The native three-tab shell of N-01: Home (S-02), Inventory (S-04) and
/// Recipes (S-05), one navigation stack per tab, and the router that every
/// cross-tab move goes through (D-X-77, ARCHITECTURE §6).
public struct RootTabs: View {
    @Bindable private var router: AppRouter
    private let home: HomeModel

    public init(router: AppRouter, home: HomeModel) {
        self.router = router
        self.home = home
    }

    public var body: some View {
        TabView(selection: tabSelection) {
            // The `Tab` API is of iOS 18; the host build of the package runs on
            // an older macOS, where only `tabItem` exists (Package.swift).
            #if os(iOS)
            Tab(value: RootTab.home) {
                TabStack(router: router, tab: .home, home: home) {
                    HomeView(model: home)
                        .fsHideNavigationBar()
                }
            } label: {
                Label(Copy.shell.home, systemImage: "house")
            }
            Tab(value: RootTab.inventory) {
                TabStack(router: router, tab: .inventory, home: home) {
                    TabRootView(tab: .inventory)
                }
            } label: {
                Label(Copy.shell.inventory, systemImage: "shippingbox")
            }
            Tab(value: RootTab.recipes) {
                TabStack(router: router, tab: .recipes, home: home) {
                    TabRootView(tab: .recipes)
                }
            } label: {
                Label(Copy.shell.recipes, systemImage: "fork.knife")
            }
            #else
            TabStack(router: router, tab: .home, home: home) {
                HomeView(model: home)
                    .fsHideNavigationBar()
            }
            .tabItem { Label(Copy.shell.home, systemImage: "house") }
            .tag(RootTab.home)
            TabStack(router: router, tab: .inventory, home: home) {
                TabRootView(tab: .inventory)
            }
            .tabItem { Label(Copy.shell.inventory, systemImage: "shippingbox") }
            .tag(RootTab.inventory)
            TabStack(router: router, tab: .recipes, home: home) {
                TabRootView(tab: .recipes)
            }
            .tabItem { Label(Copy.shell.recipes, systemImage: "fork.knife") }
            .tag(RootTab.recipes)
            #endif
        }
        .tint(FSPalette.greenDeep.color)
    }

    /// Tapping the open tab returns to its root (N-01).
    private var tabSelection: Binding<RootTab> {
        Binding(
            get: { router.tab },
            set: { router.select($0) }
        )
    }
}

/// One tab: its navigation stack, the root the card gives it, and the
/// destinations of its typed routes.
private struct TabStack<Root: View>: View {
    @Bindable var router: AppRouter
    let tab: RootTab
    let home: HomeModel
    @ViewBuilder let root: () -> Root

    var body: some View {
        NavigationStack(path: path) {
            root()
                .navigationDestination(for: AppRoute.self) { route in
                    RouteDestinationView(route: route, home: home)
                }
        }
    }

    private var path: Binding<[AppRoute]> {
        switch tab {
        case .home: $router.homePath
        case .inventory: $router.inventoryPath
        case .recipes: $router.recipesPath
        }
    }
}

/// The root of a tab until its card fills it: the surface's page title.
private struct TabRootView: View {
    let tab: RootTab

    var body: some View {
        ZStack {
            FSPaperBackground()
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.five) {
                FSTiltText(title, .screenTitle, angle: FSTilt.screenTitle(tiltIndex))
                    .fsIdentifier(identifier)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            .padding(FSSpace.inset)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fsHideNavigationBar()
    }

    private var title: String {
        switch tab {
        case .home: Copy.s02.title
        case .inventory: Copy.s04.title
        case .recipes: Copy.s05.title
        }
    }

    private var identifier: FSAccessibilityID {
        switch tab {
        case .home: FSID.S02.title
        case .inventory: FSID.S04.title
        case .recipes: FSID.S05.title
        }
    }

    /// The tilt of each surface's mockup screen (DESIGN-SYSTEM §4): 01, 02 and 04.
    private var tiltIndex: Int {
        switch tab {
        case .home: 1
        case .inventory: 3
        case .recipes: 4
        }
    }
}

/// A pushed surface until its card fills it: the surface's page title.
private struct RouteDestinationView: View {
    let route: AppRoute
    let home: HomeModel

    @ViewBuilder
    var body: some View {
        switch route {
        case .useFirst:
            UseFirstView(model: home.useFirst)
        default:
            placeholder
        }
    }

    private var placeholder: some View {
        ZStack {
            FSPaperBackground()
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.five) {
                FSTiltText(route.title, .screenTitle, angle: FSTilt.screenTitle(5))
                    .fsIdentifier(identifier)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            .padding(FSSpace.inset)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var identifier: FSAccessibilityID? {
        switch route {
        case .useFirst: FSID.S12.title
        case .settings: FSID.S13.title
        case .savedRecipes: FSID.S05.title
        case .recipe: FSID.S06.title
        case .cooking: FSID.S07.title
        case .reportProblem: FSID.S19.title
        }
    }
}

extension View {
    /// Hides the navigation bar of a tab root on the platform that has one.
    /// Tab roots have nothing behind them (N-01, D-04-1); a pushed surface
    /// keeps its back control (N-10).
    @ViewBuilder
    func fsHideNavigationBar() -> some View {
        #if os(iOS)
        toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }
}
