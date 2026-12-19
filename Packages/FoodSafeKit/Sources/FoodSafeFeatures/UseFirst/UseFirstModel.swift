import FoodSafeCore
import FoodSafeData
import FoodSafeServices
import Observation

/// The state and actions of S-12 Use First (`01-PRODUCT/SURFACE-SPECS.md`
/// S-12).
///
/// The list is the alert set of B-02 in the order of B-12, each row with the
/// detail text of B-03 (R-12-1, R-12-2). The check removes a row as `Used up`
/// through `KitchenStore.remove`, which writes the outcome of B-18, and shows
/// the Undo bar of R-00-5; `Undo` restores the row and removes the outcome.
@MainActor
@Observable
public final class UseFirstModel {
    /// One row of the alert set, with what S-12 shows of it.
    public struct AlertRow: Identifiable, Equatable, Sendable {
        public let row: Row
        public let daysLeft: Int
        public let detailText: String
        /// The catalog category for the row's picture; nil for an own item.
        public let category: IngredientCategory?
        public var id: String { row.id }

        public init(row: Row, daysLeft: Int, detailText: String, category: IngredientCategory?) {
            self.row = row
            self.daysLeft = daysLeft
            self.detailText = detailText
            self.category = category
        }
    }

    /// The Undo bar's content: the removal it can undo, and when it goes.
    public struct UndoState: Identifiable, Equatable, Sendable {
        public let removal: Removal
        public let message: String
        public let expiresAt: Double
        public var id: String { removal.record.id }

        public init(removal: Removal, message: String, expiresAt: Double) {
            self.removal = removal
            self.message = message
            self.expiresAt = expiresAt
        }
    }

    /// How long the Undo bar stays (R-00-5, D-X-80), in seconds.
    public static let undoSeconds: Double = 6

    /// The alert rows, in the order of B-12.
    public private(set) var rows: [AlertRow] = []
    /// The count text of R-00-1, the header's first line (D-12-1).
    public private(set) var headerText = Copy.attentionCount(0)
    /// The Undo bar while it can still undo, or nil.
    public private(set) var undo: UndoState?
    /// E-06 when a read or a write failed.
    public private(set) var errorText: String?
    /// True while VoiceOver runs: the bar stays until used (D-X-80). The view
    /// sets it from the environment, which a model cannot read.
    public var keepsUndoForVoiceOver = false

    private let content: ContentBundle
    private let store: KitchenStore
    private let clock: any AppClock
    private let router: AppRouter

    public init(content: ContentBundle, store: KitchenStore, clock: any AppClock, router: AppRouter) {
        self.content = content
        self.store = store
        self.clock = clock
        self.router = router
    }

    /// The first appearance of the surface: reads the list again.
    public func appeared() {
        refresh()
    }

    /// Leaving the surface ends its Undo bar (D-X-80).
    public func leaveSurface() {
        undo = nil
    }

    /// Reads the kitchen and keeps the alert set (R-12-1, R-12-5).
    public func refresh() {
        do {
            let today = clock.today()
            let sorted = StockRules.sorted(try store.stock().map(\.row), today: today)
            rows = sorted.compactMap { row in
                let days = Expiry.daysLeft(expiry: row.expiry, today: today)
                guard Expiry.isInAlert(daysLeft: days) else { return nil }
                let category = row.ingredientId.flatMap { content.ingredient($0)?.category }
                return AlertRow(
                    row: row,
                    daysLeft: days,
                    detailText: Expiry.expiresInText(daysLeft: days, isEstimate: row.isEstimate),
                    category: category
                )
            }
            headerText = Copy.attentionCount(rows.count)
            errorText = nil
        } catch {
            errorText = Copy.s18.storeBody
        }
    }

    /// The check: the row leaves as `Used up` and the Undo bar shows (R-12-3).
    public func markUsed(_ row: Row) {
        remove(row, kind: .usedUp)
    }

    /// A swipe action: the row leaves as `Thrown away`.
    public func throwAway(_ row: Row) {
        remove(row, kind: .thrownAway)
    }

    /// Puts the last removed row back and removes its outcome (R-00-5).
    public func undoRemoval() {
        guard let undo else { return }
        do {
            try store.restore(undo.removal)
            self.undo = nil
            refresh()
        } catch {
            // The bar stays so the person can try again; it still goes at its
            // time (R-00-5).
            errorText = Copy.saveFailed
        }
    }

    /// Clears the bar when its six seconds are over, unless VoiceOver holds it
    /// (R-00-5, D-X-80). The view ticks this once a second.
    public func sweep() {
        sweep(now: clock.now())
    }

    /// The same at a given instant, for a test with a fixed clock.
    public func sweep(now: Double) {
        guard let undo, !keepsUndoForVoiceOver, now >= undo.expiresAt else { return }
        self.undo = nil
    }

    /// The button of the Tips card: the Recipes tab opens, S-12 stays on the
    /// Home stack (R-12-4).
    public func findRecipes() {
        router.select(.recipes)
    }

    private func remove(_ row: Row, kind: RemovalKind) {
        do {
            let today = clock.today()
            let removal = try store.remove(
                id: row.id,
                kind: kind,
                at: EpochSeconds.whole(clock.now()),
                today: today
            )
            undo = UndoState(
                removal: removal,
                message: message(kind, name: removal.record.row.name),
                expiresAt: clock.now() + Self.undoSeconds
            )
            errorText = nil
            refresh()
        } catch {
            errorText = Copy.saveFailed
        }
    }

    /// R-00-5: the bar names what happened to the row.
    private func message(_ kind: RemovalKind, name: String) -> String {
        switch kind {
        case .usedUp: Copy.undoUsedUp(name)
        case .thrownAway: Copy.undoThrownAway(name)
        case .delete: Copy.undoDeleted(name)
        }
    }
}
