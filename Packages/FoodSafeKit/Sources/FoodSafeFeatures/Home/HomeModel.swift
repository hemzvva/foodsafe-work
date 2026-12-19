import FoodSafeCore
import FoodSafeData
import FoodSafeServices
import Observation

/// The state and actions of S-02 Home and the card S-17 This month
/// (`01-PRODUCT/SURFACE-SPECS.md` S-02, S-17).
///
/// Every number is B-21's or B-18's, computed by Core: the banner and the
/// three cards (`HomeRules.counts`), the cook-next card (`HomeRules.cookNext`
/// over the order of B-09), the cooking card (B-22) and the month's tally
/// (`Outcomes.tally`). The screen only arranges them.
@MainActor
@Observable
public final class HomeModel {
    /// One of the three count cards of S-02 (R-02-3).
    public struct Card: Identifiable, Equatable, Sendable {
        public enum Kind: String, Sendable, CaseIterable {
            case expiring, low, almost
        }

        public let kind: Kind
        public let title: String
        public let count: Int
        /// The filter the card sets on S-04 when it is tapped.
        public let filter: InventoryFilter

        public var id: Kind { kind }
        /// R-00-1: `{n} items`, `1 item`, `0 items`.
        public var countText: String { Copy.itemCount(count) }
        /// D-X-85: a card with a count of zero is not a button.
        public var isButton: Bool { count > 0 }
    }

    /// The banner's two lines (R-02-2).
    public struct Banner: Equatable, Sendable {
        public let countText: String
        public let namesText: String
    }

    /// The cook-next card (R-02-4, B-21, D-X-88).
    public struct CookNext: Equatable, Sendable {
        public let recipeId: String
        public let title: String
        public let metaText: String
        public let line: String
        /// For the dish picture's fallback (`ART-README.md` §3 rule 1).
        public let mainCategory: IngredientCategory
    }

    /// The cooking-now card (R-02-5, D-02-5).
    public struct CookingNow: Equatable, Sendable {
        public let recipeId: String
        public let title: String
        public let stepText: String
        /// The label of the timer that ends first, or nil without a timer.
        public var timerText: String?
    }

    /// The day every count is computed for (R-00-7).
    public private(set) var today: CalendarDay
    /// True when the kitchen has no row, so E-01 replaces the overview.
    public private(set) var isEmpty = true
    /// The three cards, always in the order of the spec.
    public private(set) var cards: [Card]
    /// The banner, or nil when the alert set is empty (E-05 shows instead).
    public private(set) var banner: Banner?
    public private(set) var cookNext: CookNext?
    public private(set) var cookingNow: CookingNow?
    /// The month's tally, or nil when both numbers are zero (R-17-1).
    public private(set) var month: MonthTally?
    /// M-05: an alert is new since the last time Home appeared.
    public private(set) var hasNewAlert = false
    /// E-06 for a read that failed.
    public private(set) var errorText: String?
    /// The servings chosen in S-08, kept while the app runs (R-05-3). Empty
    /// until the recipes card fills it.
    public var chosenServings: [String: Int] = [:]
    /// The add picker's sheet (N-03).
    public var isAddPresented = false

    public let content: ContentBundle
    /// S-12, entered from the banner and from the daily reminder (N-07, N-09).
    public let useFirst: UseFirstModel

    private let store: KitchenStore
    private let clock: any AppClock
    private let router: AppRouter
    private var session: SessionRecord?
    private var alertIds: Set<String> = []
    private var lastSeenAlertIds: Set<String> = []
    private var hasAppeared = false

    public init(content: ContentBundle, store: KitchenStore, clock: any AppClock, router: AppRouter) {
        self.content = content
        self.store = store
        self.clock = clock
        self.router = router
        today = clock.today()
        cards = []
        useFirst = UseFirstModel(content: content, store: store, clock: clock, router: router)
    }

    /// R-02-8: rows and no alert.
    public var isCalm: Bool {
        !isEmpty && banner == nil
    }

    /// S-17's kind line: only when something was used in time and nothing was
    /// thrown away.
    public var monthNote: String? {
        guard let month, month.thrownAway == 0, month.usedInTime >= 1 else { return nil }
        return Copy.s17.note
    }

    /// The first appearance of the surface: reads everything again, and draws
    /// the attention pulse once when an alert is new (M-05).
    public func appeared() {
        refresh()
        hasNewAlert = hasAppeared && !alertIds.subtracting(lastSeenAlertIds).isEmpty
        lastSeenAlertIds = alertIds
        hasAppeared = true
    }

    /// Reads the kitchen, the session and the month's outcomes again and
    /// recomputes every number (R-02-7, R-00-7).
    public func refresh() {
        today = clock.today()
        do {
            let rows = try store.stock().map(\.row)
            session = try store.session()
            let events = try store.outcomes(inMonthOf: today)
            apply(rows: rows, tally: Outcomes.tally(events, today: today))
            errorText = nil
        } catch {
            errorText = Copy.s18.storeBody
        }
    }

    /// The one-second refresh of the cooking card's countdown (R-02-5).
    public func tick() {
        guard cookingNow != nil else { return }
        cookingNow?.timerText = firstTimerText()
    }

    // MARK: - Where a tap leads (N-05, N-07)

    /// The banner opens S-12.
    public func openBanner() {
        useFirst.appeared()
        router.openUseFirst()
    }

    /// A card with a count switches to Inventory with its filter (R-02-3).
    public func openCard(_ card: Card) {
        guard card.isButton else { return }
        router.openInventory(card.filter)
    }

    public func openSaved() {
        router.openSavedRecipes()
    }

    public func openSettings() {
        router.openSettings()
    }

    /// Cook next pushes S-06 of the recipe on the Recipes tab (N-05).
    public func openCookNext() {
        guard let cookNext else { return }
        router.openRecipe(id: cookNext.recipeId)
    }

    /// Cooking now pushes S-07 on the Recipes tab (N-05).
    public func openCooking() {
        guard cookingNow != nil else { return }
        router.openCooking()
    }

    /// The floating plus presents S-15 (N-03).
    public func presentAdd() {
        isAddPresented = true
    }

    public func dismissAdd() {
        isAddPresented = false
    }

    // MARK: - The numbers

    private func apply(rows: [Row], tally: MonthTally) {
        isEmpty = rows.isEmpty
        let counts = HomeRules.counts(rows: rows, today: today)
        // E-01 replaces the whole overview of an empty kitchen (A-02-4).
        cards = rows.isEmpty ? [] : [
            Card(kind: .expiring, title: Copy.s02.cardExpiring, count: counts.expiringSoon, filter: .expiring),
            Card(kind: .low, title: Copy.s02.cardLow, count: counts.lowStock, filter: .low),
            Card(kind: .almost, title: Copy.s02.cardAlmost, count: counts.almostEmpty, filter: .almost),
        ]
        if counts.alertCount > 0 {
            banner = Banner(
                countText: Copy.attentionCount(counts.alertCount),
                namesText: Copy.alertNames(counts.alertRows, more: counts.alertCount - counts.alertRows.count)
            )
        } else {
            banner = nil
        }
        alertIds = Set(StockRules.sorted(rows, today: today).filter { row in
            Expiry.isInAlert(daysLeft: Expiry.daysLeft(expiry: row.expiry, today: today))
        }.map(\.id))
        cookNext = makeCookNext(rows: rows)
        cookingNow = makeCookingNow()
        month = tally.usedInTime + tally.thrownAway > 0 ? tally : nil
    }

    private func makeCookNext(rows: [Row]) -> CookNext? {
        let matches = Matching.suggestions(
            content: content,
            rows: rows,
            today: today,
            servings: chosenServings
        )
        guard let match = HomeRules.cookNext(matches) else { return nil }
        let category = match.recipe.lines.first
            .flatMap { content.ingredient($0.ingredientId)?.category } ?? .others
        return CookNext(
            recipeId: match.recipe.id,
            title: match.recipe.title,
            metaText: Copy.recipeMeta(minutes: match.recipe.totalMinutes, servings: match.servings),
            line: HomeRules.cookNextLine(match, content: content),
            mainCategory: category
        )
    }

    private func makeCookingNow() -> CookingNow? {
        guard let session, let recipe = content.recipe(session.recipeId) else { return nil }
        return CookingNow(
            recipeId: session.recipeId,
            title: recipe.title,
            stepText: Copy.stepOf(session.currentStep, recipe.steps.count),
            timerText: firstTimerText()
        )
    }

    private func firstTimerText() -> String? {
        guard let timer = session?.timers.min(by: { $0.times.endsAt < $1.times.endsAt }) else {
            return nil
        }
        return Timers.label(timer.times, now: clock.now())
    }
}
