import SwiftUI

/// A capsule chip: `green` with `onGreen` when selected, `card` with `ink` and
/// a `lineSoft` edge when not (`DESIGN-SYSTEM.md` §3, `COLOUR.md` rule 5). The
/// drawing is 40 points high, the tap area 44. With no action it is not a
/// control and is not announced as one (R-00-4).
public struct FSChip: View {
    private let title: String
    private let isSelected: Bool
    private let item: Int
    private let id: FSAccessibilityID?
    private let action: (() -> Void)?

    @Environment(\.haptics) private var haptics

    public init(
        _ title: String,
        isSelected: Bool = false,
        item: Int = 0,
        id: FSAccessibilityID? = nil,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.isSelected = isSelected
        self.item = item
        self.id = id
        self.action = action
    }

    public var body: some View {
        Group {
            if let action {
                Button {
                    haptics.play(.selection)
                    action()
                } label: {
                    label
                }
                .buttonStyle(.plain)
            } else {
                label
            }
        }
        .fsIdentifier(id)
    }

    private var label: some View {
        FSTiltShell(FSTilt.chip(item), interactive: true) {
            FSText(
                title,
                .label,
                tint: isSelected ? FSPalette.onGreen : FSPalette.ink
            )
            .padding(.horizontal, FSSpace.Rhythm.five)
            .frame(minHeight: FSMetric.chipDrawnHeight)
            .background {
                Capsule().fill(isSelected ? FSPalette.green.color : FSPalette.card.color)
            }
            .overlay {
                Capsule().strokeBorder(
                    isSelected ? FSPalette.greenStroke.color : FSPalette.lineSoft.color,
                    lineWidth: FSStroke.hair
                )
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
