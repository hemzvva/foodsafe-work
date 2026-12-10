import SwiftUI

/// The named haptics of `MOTION-AND-HAPTICS.md` §4. A haptic is never the only
/// sign of a result, and a phone without one loses nothing.
public enum FSHaptic: String, Sendable, CaseIterable {
    case selection
    case impactLight
    case success
    case warning
    case impactMedium
}

/// The haptics seam. T-01 declares the protocol that the design helpers call;
/// the system implementation belongs to the Services layer
/// (`03-ENGINEERING/ARCHITECTURE.md` §4).
public protocol Haptics: Sendable {
    /// Plays one named haptic, or does nothing when the phone has none.
    func play(_ haptic: FSHaptic)
}

/// The default: a phone or a test with no haptic engine.
public struct NoHaptics: Haptics {
    public init() {}
    public func play(_ haptic: FSHaptic) {}
}

private struct HapticsKey: EnvironmentKey {
    static let defaultValue: any Haptics = NoHaptics()
}

extension EnvironmentValues {
    /// The haptics of the current environment.
    public var haptics: any Haptics {
        get { self[HapticsKey.self] }
        set { self[HapticsKey.self] = newValue }
    }
}
