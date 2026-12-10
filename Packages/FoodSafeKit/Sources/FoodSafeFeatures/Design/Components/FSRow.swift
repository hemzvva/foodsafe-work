import SwiftUI

/// The shared row of a list: `card` fill, `radius.row`, a `lineSoft` outline,
/// a minimum height, and the alternating tilt of `DESIGN-SYSTEM.md` §4 that
/// stops after the tenth row. The caller composes its content.
public struct FSRow<Content: View>: View {
    private let id: FSAccessibilityID?
    private let position: Int
    private let minHeight: CGFloat
    private let content: Content

    public init(
        position: Int = 0,
        minHeight: CGFloat = FSMetric.inventoryRowMinHeight,
        id: FSAccessibilityID? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.id = id
        self.position = position
        self.minHeight = minHeight
        self.content = content()
    }

    public var body: some View {
        FSTiltShell(FSTilt.cardAndRow(position)) {
            HStack(spacing: FSSpace.Rhythm.three) {
                content
            }
            .padding(.horizontal, FSSpace.Rhythm.four)
            .padding(.vertical, FSSpace.Rhythm.two)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: FSRadius.row, style: .continuous)
                    .fill(FSPalette.card.color)
            }
            .overlay {
                RoundedRectangle(cornerRadius: FSRadius.row, style: .continuous)
                    .strokeBorder(FSPalette.lineSoft.color, lineWidth: FSStroke.card)
            }
        }
        .fsIdentifier(id)
    }
}
