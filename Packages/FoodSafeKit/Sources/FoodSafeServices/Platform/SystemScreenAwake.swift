#if canImport(UIKit)
import UIKit

/// The real screen-awake switch: the app's idle timer, on while cooking
/// (R-07-10).
public struct SystemScreenAwake: ScreenAwake {
    public init() {}

    @MainActor public func keepOn() {
        UIApplication.shared.isIdleTimerDisabled = true
    }

    @MainActor public func restore() {
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
#endif
