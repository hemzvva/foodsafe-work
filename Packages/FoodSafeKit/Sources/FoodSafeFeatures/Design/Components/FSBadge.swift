import FoodSafeCore
import SwiftUI

/// A capsule badge: the text comes from Core, the colours from one variant of
/// `COLOUR.md` §3. A badge is never identified by colour alone: it always says
/// its words (`ACCESSIBILITY.md` §3 rule 2).
public struct FSBadge: View {
    private let text: String
    private let variant: FSPalette.Variant

    public init(_ text: String, variant: FSPalette.Variant) {
        self.text = text
        self.variant = variant
    }

    /// The date badge of B-03: `Soon` or `Expired`, in the expiring variant.
    public init(_ badge: Badge) {
        self.init(badge.rawValue, variant: .expiring)
    }

    public var body: some View {
        FSText(text, .badge, tint: variant.text)
            .padding(.horizontal, FSSpace.Rhythm.two)
            .padding(.vertical, FSSpace.Rhythm.one)
            .frame(minHeight: FSMetric.statusPillMinHeight)
            .background {
                Capsule().fill(variant.surface.color)
            }
    }
}
