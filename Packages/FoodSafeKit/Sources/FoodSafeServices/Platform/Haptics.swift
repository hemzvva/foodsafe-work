/// The named haptics of `02-DESIGN/MOTION-AND-HAPTICS.md` §4.
///
/// A haptic is never the only sign of a result, and a phone without a haptic
/// engine loses nothing.
public enum FSHaptic: String, Sendable, CaseIterable, Equatable {
    case selection
    case impactLight
    case success
    case warning
    case impactMedium
}

/// The haptics seam (ARCHITECTURE §4). The real type is `SystemHaptics`; the
/// design helpers call it through `SwiftUI`'s environment value, which
/// `FoodSafeFeatures` declares.
public protocol Haptics: Sendable {
    /// Plays one named haptic, or does nothing when the phone has none.
    @MainActor func play(_ haptic: FSHaptic)
}
