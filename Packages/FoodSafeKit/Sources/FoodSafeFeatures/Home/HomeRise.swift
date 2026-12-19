import SwiftUI

/// M-04: on the first appearance of a launch a Home block rises into place
/// (offset to 0 and a fade, `Motion.standard`, 0.04 s after the block before).
/// Under Reduce Motion there is no rise, only the cross-fade.
struct HomeRise: ViewModifier {
    let appeared: Bool
    let index: Int

    @Environment(\.fsReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : FSMetric.cardRise)
            .animation(reveal, value: appeared)
    }

    private var reveal: Animation? {
        guard let animation = FSMotion.animation(.standard, reduceMotion: reduceMotion) else {
            return nil
        }
        return reduceMotion ? animation : animation.delay(Double(index) * FSMotion.stagger)
    }
}

extension View {
    /// The rise of one Home block at its place in the order.
    func homeRise(_ appeared: Bool, index: Int) -> some View {
        modifier(HomeRise(appeared: appeared, index: index))
    }
}
