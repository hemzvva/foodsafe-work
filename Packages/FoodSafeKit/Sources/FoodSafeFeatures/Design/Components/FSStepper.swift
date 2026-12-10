import SwiftUI

/// The amount stepper: a minus, the amount in `amountDisplay`, a plus. The
/// values it shows and whether each button is enabled are worked out by Core
/// (B-24, `StepperRules`); the component never does that arithmetic itself.
public struct FSStepper: View {
    private let amountText: String
    private let label: String
    private let onDecrement: (() -> Void)?
    private let onIncrement: (() -> Void)?

    @Environment(\.haptics) private var haptics

    /// - Parameters:
    ///   - amountText: the amount as Core writes it (B-05).
    ///   - label: what is counted, such as `Servings`.
    ///   - onDecrement: nil when B-24 gives no smaller value.
    ///   - onIncrement: nil when B-24 gives no larger value.
    public init(
        amountText: String,
        label: String,
        onDecrement: (() -> Void)?,
        onIncrement: (() -> Void)?
    ) {
        self.amountText = amountText
        self.label = label
        self.onDecrement = onDecrement
        self.onIncrement = onIncrement
    }

    public var body: some View {
        HStack(spacing: FSSpace.Rhythm.five) {
            stepButton(sign: "-", accessibilityLabel: "Decrease \(label)", action: onDecrement)
            FSText(amountText, .amountDisplay)
                .frame(minWidth: FSMetric.minimumTap)
                .accessibilityLabel(label)
                .accessibilityValue(amountText)
            stepButton(sign: "+", accessibilityLabel: "Increase \(label)", action: onIncrement)
        }
        .accessibilityElement(children: .contain)
    }

    private func stepButton(
        sign: String,
        accessibilityLabel: String,
        action: (() -> Void)?
    ) -> some View {
        Button {
            haptics.play(.selection)
            action?()
        } label: {
            FSText(sign, .button)
                .frame(width: FSMetric.iconButtonDrawn, height: FSMetric.iconButtonDrawn)
                .background {
                    Circle().fill(FSPalette.card.color)
                }
                .overlay {
                    Circle().strokeBorder(FSPalette.lineStrong.color, lineWidth: FSStroke.hair)
                }
                .frame(width: FSMetric.iconButtonTap, height: FSMetric.iconButtonTap)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
        .opacity(action == nil ? FSPress.dimmedOpacity : 1)
        .accessibilityLabel(accessibilityLabel)
    }
}
