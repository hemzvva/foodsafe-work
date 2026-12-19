import SwiftUI

/// The spacing scale of `02-DESIGN/DESIGN-SYSTEM.md` §1. A view takes a token,
/// never a number.
public enum FSSpace {
    /// The side margin of every content screen.
    public static let inset: CGFloat = 18
    /// The side margin of the welcome screen only.
    public static let insetWelcome: CGFloat = 24
    /// The seven-step rhythm that replaces bare numbers between elements.
    public enum Rhythm {
        public static let one: CGFloat = 3
        public static let two: CGFloat = 5
        public static let three: CGFloat = 8
        public static let four: CGFloat = 11
        public static let five: CGFloat = 14
        public static let six: CGFloat = 18
        public static let seven: CGFloat = 24
    }
    /// The gap between stacked cards and rows.
    public static let stack: CGFloat = 8
    /// A label above a field, chip to chip.
    public static let tight: CGFloat = 5
    /// Between category tiles.
    public static let tile: CGFloat = 8
    /// Above a section heading.
    public static let section: CGFloat = 18
}

/// The corner radii of `DESIGN-SYSTEM.md` §2.
public enum FSRadius {
    public static let card: CGFloat = 15
    public static let row: CGFloat = 14
    public static let tile: CGFloat = 16
    public static let input: CGFloat = 13
    public static let search: CGFloat = 21
    /// The recipe hero picture, top corners only.
    public static let hero: CGFloat = 4
}

/// The line widths of `DESIGN-SYSTEM.md` §2.
public enum FSStroke {
    public static let hair: CGFloat = 0.8
    public static let card: CGFloat = 1.0
}

/// The minimum sizes of the components of `DESIGN-SYSTEM.md` §3. Heights are
/// minimums: a component grows with its text and never clips.
public enum FSMetric {
    /// The floor of every tap area (`ACCESSIBILITY.md` §1 rule 3).
    public static let minimumTap: CGFloat = 44
    public static let primaryButtonMinHeight: CGFloat = 56
    public static let secondaryButtonMinHeight: CGFloat = 48
    public static let fieldMinHeight: CGFloat = 48
    public static let noteFieldMinHeight: CGFloat = 72
    public static let searchFieldMinHeight: CGFloat = 44
    public static let chipDrawnHeight: CGFloat = 40
    public static let chipTapSize: CGFloat = 44
    public static let statusPillMinHeight: CGFloat = 28
    public static let categoryTileMinHeight: CGFloat = 82
    public static let inventoryRowMinHeight: CGFloat = 64
    public static let recipeCardMinHeight: CGFloat = 140
    public static let mealCardMinHeight: CGFloat = 137
    public static let swapRowMinHeight: CGFloat = 65
    public static let priorityRowMinHeight: CGFloat = 71
    public static let settingsRowMinHeight: CGFloat = 64
    public static let alertBannerMinHeight: CGFloat = 56
    public static let iconButtonDrawn: CGFloat = 34
    public static let iconButtonTap: CGFloat = 44
    public static let checkboxDrawn: CGFloat = 22
    public static let checkboxTap: CGFloat = 44
    public static let stepNumber: CGFloat = 30
    public static let progressTroughWidth: CGFloat = 242
    public static let progressTroughHeight: CGFloat = 17
    public static let addButton: CGFloat = 56
    /// The offset of the floating add button from the right edge and the tab bar.
    public static let addButtonInset: CGFloat = 18
    public static let addButtonAboveTabBar: CGFloat = 12
    /// The picture sizes of an inventory row (`prose`: 48 to 54).
    public static let inventoryRowArt: CGFloat = 54
    /// The largest shadow that `COLOUR.md` allows: one soft shadow of 2 pt.
    public static let shadowRadius: CGFloat = 2
    /// M-05: the attention dot of the banner.
    public static let attentionDot: CGFloat = 8
    /// M-04: how far a card rises into place.
    public static let cardRise: CGFloat = 12
    /// M-05: how far the attention dot grows in one pulse.
    public static let attentionPulse: CGFloat = 1.2
}

/// The pressed state of a control. `DESIGN-SYSTEM.md` §3 says a pressed primary
/// button has a darker fill and moves down one point; the palette has no darker
/// green, so the fill is darkened by this amount rather than a new colour being
/// added to `tokens.json` (see `05-PLAN/QUESTIONS.md`).
public enum FSPress {
    /// How far a pressed control moves down.
    public static let offset: CGFloat = 1
    /// The brightness change of the pressed primary fill.
    public static let darken: Double = -0.05
    /// The opacity of a pressed text button and of a disabled control.
    public static let dimmedOpacity: Double = 0.6
}

/// The tilts of `DESIGN-SYSTEM.md` §4. Positive is clockwise. A tilt is a
/// value of a table indexed by a stable key; no random number is drawn.
public enum FSTilt {
    /// The twelve measured values of the mockup's screen titles. A surface
    /// takes the value of its mockup screen; a new surface takes the next one.
    public static let screenTitlePool: [Double] = [
        -1.0, 0.85, -0.65, 0.8, -0.85, 0.75, -0.95, 0.8, -0.65, 0.9, -0.8, 0.65,
    ]
    /// Section headings alternate by order on the screen.
    public static let sectionHeading: [Double] = [-0.8, 0.65]
    public static let primaryButton: Double = -0.65
    public static let secondaryButton: Double = 0.55
    /// Chips repeat after the third.
    public static let chip: [Double] = [-0.7, 0.55, -0.35]
    /// Category tiles repeat after the seventh.
    public static let categoryTile: [Double] = [-0.45, 0.55, -0.35, 0.8, 0.3, -0.6, 0.55]
    /// Cards and rows alternate; `+0.55` is capped at the largest measured card tilt.
    public static let cardAndRow: [Double] = [-0.45, 0.45]
    /// A list longer than ten rows stops tilting after the tenth.
    public static let cardAndRowLimit = 10
    /// Fields stay within this angle either way.
    public static let fieldMax: Double = 0.25
    /// A picture thumbnail inside its frame alternates.
    public static let thumbnail: [Double] = [-0.7, 0.7]
    public static let welcomeWordmark: Double = -4.5
    public static let welcomeTagline: Double = -1.2
    /// The largest absolute value of any tilt, for the gallery's cap check.
    public static let cap: Double = 4.5

    /// The title tilt of the surface at `index` of the pool's order.
    public static func screenTitle(_ index: Int) -> Double {
        screenTitlePool[index % screenTitlePool.count]
    }

    /// The heading tilt of the heading at `order` on a screen.
    public static func sectionHeading(_ order: Int) -> Double {
        sectionHeading[order % sectionHeading.count]
    }

    /// The chip tilt of the chip at `item`.
    public static func chip(_ item: Int) -> Double {
        chip[item % chip.count]
    }

    /// The tile tilt of the tile at `item`.
    public static func categoryTile(_ item: Int) -> Double {
        categoryTile[item % categoryTile.count]
    }

    /// The tilt of a card or row at `position`; zero after the tenth row.
    public static func cardAndRow(_ position: Int) -> Double {
        position >= cardAndRowLimit ? 0 : cardAndRow[position % cardAndRow.count]
    }

    /// The field tilt for a signed fraction from -1 to 1.
    public static func field(_ fraction: Double) -> Double {
        fieldMax * max(-1, min(1, fraction))
    }

    /// The thumbnail tilt at `item`.
    public static func thumbnail(_ item: Int) -> Double {
        thumbnail[item % thumbnail.count]
    }

    /// Tilt is off from the first accessibility size upward (`DESIGN-SYSTEM.md` §4 rule 4).
    public static func isEnabled(_ size: DynamicTypeSize) -> Bool {
        !size.isAccessibilitySize
    }
}
