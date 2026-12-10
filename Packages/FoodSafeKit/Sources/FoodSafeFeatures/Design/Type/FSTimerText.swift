import SwiftUI

/// The fixed cells of a timer (`02-DESIGN/TYPOGRAPHY.md` §5, TY-06). None of
/// the five fonts has tabular digits, so each character is drawn in its own
/// cell: a digit cell is 0.48 times the scaled point size and a colon cell 0.22,
/// both at least the widest measured advance.
public enum FSDigitCell: Sendable {
    /// The widest Caveat Brush digit advance is 0.470 em; the cell is 0.48.
    public static let digitWidthFactor: CGFloat = 0.48
    /// The Caveat Brush colon advances 0.207 em; the cell is 0.22.
    public static let colonWidthFactor: CGFloat = 0.22
    /// The widest digit advance measured in the fonts manifest.
    public static let widestDigitAdvance: CGFloat = 0.470
    /// The measured colon advance.
    public static let colonAdvance: CGFloat = 0.207

    /// The width of one character's cell at a scaled point size.
    public static func width(of character: Character, pointSize: CGFloat) -> CGFloat {
        (character == ":" ? colonWidthFactor : digitWidthFactor) * pointSize
    }

    /// The width of a whole `MM:SS` or `H:MM:SS` text at a scaled point size.
    public static func width(of text: String, pointSize: CGFloat) -> CGFloat {
        text.reduce(0) { $0 + width(of: $1, pointSize: pointSize) }
    }
}

/// Timer digits in fixed cells, in a Caveat Brush role, with one spoken label
/// for the whole group (`TYPOGRAPHY.md` §5).
public struct FSTimerText: View {
    private let text: String
    private let role: FSTextRole
    private let spokenLabel: String

    @ScaledMetric private var scaledSize: CGFloat

    /// - Parameters:
    ///   - text: the digits, such as `03:41`, already written by Core (B-22).
    ///   - role: `timerDigits` or `timerDigitsSmall`.
    ///   - spokenLabel: the whole value in words, such as `3 minutes 34 seconds left`.
    public init(_ text: String, role: FSTextRole = .timerDigits, spokenLabel: String) {
        self.text = text
        self.role = role
        self.spokenLabel = spokenLabel
        _scaledSize = ScaledMetric(wrappedValue: role.size, relativeTo: role.style)
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.indices), id: \.self) { index in
                let character = text[index]
                Text(verbatim: String(character))
                    .font(.custom(FSFace.caveatBrush.rawValue, fixedSize: scaledSize))
                    .frame(width: FSDigitCell.width(of: character, pointSize: scaledSize))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
    }
}
