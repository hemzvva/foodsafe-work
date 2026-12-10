#if canImport(UIKit)
import UIKit

/// The real haptics, with UIKit's feedback generators
/// (`02-DESIGN/MOTION-AND-HAPTICS.md` §4).
public struct SystemHaptics: Haptics {
    public init() {}

    @MainActor public func play(_ haptic: FSHaptic) {
        switch haptic {
        case .selection:
            UISelectionFeedbackGenerator().selectionChanged()
        case .impactLight:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .impactMedium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        case .warning:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }
}
#endif
