import SwiftUI

/// How far a role may scale, from `02-DESIGN/TYPOGRAPHY.md` §6.
public enum FSTypeLimit: Sendable, Equatable {
    /// Scales with every Dynamic Type size.
    case none
    /// Grows no further than the size.
    case capped(DynamicTypeSize)
    /// Does not shrink below the size.
    case floor(DynamicTypeSize)
}

/// The 21 text roles of `02-DESIGN/TYPOGRAPHY.md` §3. This is the only table
/// that names a face, a size and a Dynamic Type style together; a view uses a
/// role and never `Font.custom` (TY-02).
public enum FSTextRole: String, Sendable, CaseIterable {
    case wordmarkHero, wordmark, screenTitle, recipeTitle, sectionTitle, itemTitle
    case button, secondaryAction, label, body, reading, field, metadata, caption
    case tabLabel, note, tagline, badge, amountDisplay, timerDigits, timerDigitsSmall

    public var face: FSFace {
        switch self {
        case .wordmarkHero, .wordmark, .badge, .amountDisplay, .timerDigits, .timerDigitsSmall:
            .caveatBrush
        case .screenTitle, .recipeTitle, .sectionTitle, .itemTitle, .button, .secondaryAction:
            .kalamBold
        case .label:
            .kalamRegular
        case .note, .tagline:
            .kalamLight
        case .body, .reading, .field, .metadata, .caption, .tabLabel:
            .patrickHand
        }
    }

    /// Points at the default text size (Large).
    public var size: CGFloat {
        switch self {
        case .wordmarkHero: 64
        case .wordmark: 40
        case .screenTitle: 30
        case .recipeTitle: 34
        case .sectionTitle: 21
        case .itemTitle: 18
        case .button: 18
        case .secondaryAction: 16
        case .label: 16
        case .body: 18
        case .reading: 22
        case .field: 18
        case .metadata: 15
        case .caption: 14
        case .tabLabel: 12
        case .note: 20
        case .tagline: 22
        case .badge: 18
        case .amountDisplay: 28
        case .timerDigits: 64
        case .timerDigitsSmall: 28
        }
    }

    public var style: Font.TextStyle {
        switch self {
        case .wordmarkHero, .wordmark, .recipeTitle, .timerDigits: .largeTitle
        case .screenTitle: .title
        case .sectionTitle: .title3
        case .itemTitle, .button: .headline
        case .secondaryAction, .label, .badge: .callout
        case .body, .field: .body
        case .reading, .note, .tagline: .title3
        case .metadata: .subheadline
        case .caption: .footnote
        case .tabLabel: .caption
        case .amountDisplay, .timerDigitsSmall: .title
        }
    }

    public var limit: FSTypeLimit {
        switch self {
        case .label, .badge, .tabLabel: .capped(.xxxLarge)
        case .timerDigits: .capped(.accessibility2)
        case .note, .tagline: .floor(.large)
        default: .none
        }
    }

    /// The line height rule TY-09: Kalam text of more than one line is set at
    /// 1.25 times its point size. The others keep the font's own line box.
    public var lineHeightMultiple: Double? {
        face.isKalam ? 1.25 : nil
    }

    /// The font of the role, after the Bold Text mapping.
    public func font(boldText: Bool = false) -> Font {
        .custom(FSLegibility.face(face, boldText: boldText).rawValue, size: size, relativeTo: style)
    }
}
