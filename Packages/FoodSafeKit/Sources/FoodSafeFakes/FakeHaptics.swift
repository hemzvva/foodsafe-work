#if DEBUG
import FoodSafeServices

/// The haptics seam for tests: records every haptic played.
@MainActor
public final class FakeHaptics: Haptics {
    public private(set) var played: [FSHaptic] = []

    public init() {}

    public func play(_ haptic: FSHaptic) {
        played.append(haptic)
    }
}
#endif
