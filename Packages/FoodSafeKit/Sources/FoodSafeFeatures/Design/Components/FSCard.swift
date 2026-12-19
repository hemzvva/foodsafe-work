import SwiftUI

/// The general card of the app: `card` fill, `radius.card`, a `lineSoft`
/// outline of `stroke.card`, and a tilt from the card table of
/// `DESIGN-SYSTEM.md` §4. It takes content and a model value, never a rule.
public struct FSCard<Content: View>: View {
    private let id: FSAccessibilityID?
    private let tilt: Double
    private let padding: CGFloat
    private let fill: FSPaletteColor
    private let content: Content

    public init(
        id: FSAccessibilityID? = nil,
        tilt: Double = 0,
        padding: CGFloat = FSSpace.Rhythm.four,
        fill: FSPaletteColor = FSPalette.card,
        @ViewBuilder content: () -> Content
    ) {
        self.id = id
        self.tilt = tilt
        self.padding = padding
        self.fill = fill
        self.content = content()
    }

    public var body: some View {
        FSTiltShell(tilt) {
            content
                .padding(padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background {
                    RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                        .fill(fill.color)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                        .strokeBorder(FSPalette.lineSoft.color, lineWidth: FSStroke.card)
                }
        }
        .fsIdentifier(id)
    }
}

/// A section heading, in the `sectionTitle` role, tilted by its order on the
/// screen (`DESIGN-SYSTEM.md` §4).
public struct FSSectionHeader: View {
    private let title: String
    private let order: Int
    private let id: FSAccessibilityID?

    public init(_ title: String, order: Int = 0, id: FSAccessibilityID? = nil) {
        self.title = title
        self.order = order
        self.id = id
    }

    public var body: some View {
        FSTiltText(title, .sectionTitle, angle: FSTilt.sectionHeading(order))
            .frame(maxWidth: .infinity, alignment: .leading)
            .fsIdentifier(id)
    }
}
