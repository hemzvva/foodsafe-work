#if DEBUG
import FoodSafeServices

/// The screen-awake seam for tests: records every switch.
@MainActor
public final class FakeScreenAwake: ScreenAwake {
    public enum Call: Sendable, Equatable {
        case keepOn
        case restore
    }

    public private(set) var calls: [Call] = []

    public init() {}

    public func keepOn() {
        calls.append(.keepOn)
    }

    public func restore() {
        calls.append(.restore)
    }
}
#endif
