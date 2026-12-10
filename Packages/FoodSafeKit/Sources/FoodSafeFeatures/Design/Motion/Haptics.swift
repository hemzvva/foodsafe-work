import FoodSafeServices
import SwiftUI

/// The default: a phone or a test with no haptic engine.
public struct NoHaptics: Haptics {
    public init() {}
    @MainActor public func play(_ haptic: FSHaptic) {}
}

private struct HapticsKey: EnvironmentKey {
    static let defaultValue: any Haptics = NoHaptics()
}

extension EnvironmentValues {
    /// The haptics of the current environment. The seam lives in
    /// `FoodSafeServices`; this is only the SwiftUI plumbing.
    public var haptics: any Haptics {
        get { self[HapticsKey.self] }
        set { self[HapticsKey.self] = newValue }
    }
}
