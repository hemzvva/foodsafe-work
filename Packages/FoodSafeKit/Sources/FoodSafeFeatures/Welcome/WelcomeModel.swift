import FoodSafeData
import Observation

/// The state and actions of S-01 Welcome (SURFACE-SPECS S-01).
///
/// One control: `Get Started` writes `welcomeDone` and tells the shell to show
/// S-14. A failed write shows E-06 under the button and keeps the screen
/// (R-01-3). Whether the screen shows at all is N-08's decision, made by the
/// launch router.
@MainActor
@Observable
public final class WelcomeModel {
    /// E-06 under the button, or nil.
    public private(set) var errorText: String?
    /// True after `welcomeDone` was stored.
    public private(set) var isPassed = false

    private let store: KitchenStore
    private let onPassed: @MainActor () -> Void

    public init(store: KitchenStore, onPassed: @escaping @MainActor () -> Void = {}) {
        self.store = store
        self.onPassed = onPassed
    }

    /// Marks the welcome as passed and shows S-14. On a failed write the
    /// screen stays and E-06 shows (R-01-3).
    public func getStarted() async {
        do {
            try store.setWelcomeDone()
            errorText = nil
            isPassed = true
            onPassed()
        } catch {
            errorText = Copy.saveFailed
        }
    }
}
