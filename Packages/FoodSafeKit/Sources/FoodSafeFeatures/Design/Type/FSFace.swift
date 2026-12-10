/// One of the five fonts of `02-DESIGN/TYPOGRAPHY.md` §1. The raw value is the
/// PostScript name, the only name used in code.
public enum FSFace: String, Sendable, CaseIterable {
    case patrickHand = "PatrickHand-Regular"
    case caveatBrush = "CaveatBrush-Regular"
    case kalamLight = "Kalam-Light"
    case kalamRegular = "Kalam-Regular"
    case kalamBold = "Kalam-Bold"

    /// Whether this is one of the Kalam faces, which are set with a tighter
    /// line height and never carry a digit (TY-04, TY-09).
    public var isKalam: Bool {
        self == .kalamLight || self == .kalamRegular || self == .kalamBold
    }
}
