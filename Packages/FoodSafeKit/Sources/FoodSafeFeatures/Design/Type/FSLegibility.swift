import SwiftUI

/// The Bold Text mapping of `02-DESIGN/TYPOGRAPHY.md` §6. SwiftUI exposes the
/// setting as `legibilityWeight` and does not say that custom fonts follow it,
/// so the app maps it itself (TY-10).
public enum FSLegibility {
    /// The face to draw a role in when Bold Text is on or off.
    public static func face(_ face: FSFace, boldText: Bool) -> FSFace {
        guard boldText else { return face }
        switch face {
        case .kalamLight: return .kalamRegular
        case .kalamRegular: return .kalamBold
        case .kalamBold: return .kalamBold
        case .patrickHand: return .patrickHand
        case .caveatBrush: return .caveatBrush
        }
    }

    /// The text colour after Bold Text. Patrick Hand has no bolder cut, so its
    /// soft text becomes `ink` instead.
    public static func text(_ colour: FSPaletteColor, face: FSFace, boldText: Bool) -> FSPaletteColor {
        boldText && face == .patrickHand && colour == FSPalette.inkSoft ? FSPalette.ink : colour
    }
}
