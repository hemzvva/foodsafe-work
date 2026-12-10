import SwiftUI

/// One colour of `02-DESIGN/tokens.json`, with the hex text of the file and
/// its channels as numbers, so that a test can compare both and compute a
/// contrast ratio without a renderer (`02-DESIGN/COLOUR.md`).
public struct FSPaletteColor: Sendable, Hashable {
    /// The key of the colour in `tokens.json`, such as `greenWash`.
    public let name: String
    /// The value of the colour in `tokens.json`, upper case with the `#`.
    public let hex: String
    public let red: Double
    public let green: Double
    public let blue: Double

    /// The colour as SwiftUI draws it. Opacity is always 1: the palette has no
    /// translucent colour.
    public var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }

    /// Reads a hex colour of six digits, with or without the `#`.
    public init(name: String, hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        self.name = name
        self.hex = "#" + digits.uppercased()
        var value: UInt64 = 0
        for scalar in digits.unicodeScalars {
            value = value * 16 + UInt64(Character(scalar).hexDigitValue ?? 0)
        }
        red = Double((value >> 16) & 0xFF) / 255
        green = Double((value >> 8) & 0xFF) / 255
        blue = Double(value & 0xFF) / 255
    }

    /// The WCAG 2 relative luminance of the colour.
    public var relativeLuminance: Double {
        func channel(_ value: Double) -> Double {
            value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }

    /// The WCAG 2 contrast ratio of two colours, from 1 to 21.
    public func contrast(with other: FSPaletteColor) -> Double {
        let lighter = max(relativeLuminance, other.relativeLuminance)
        let darker = min(relativeLuminance, other.relativeLuminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}

/// The single source of the app's colours, equal to `02-DESIGN/tokens.json`
/// (`02-DESIGN/COLOUR.md`). A view names a token through this type and never
/// writes a literal colour.
public enum FSPalette {
    // MARK: Surfaces

    /// The screen background, flat.
    public static let paper = FSPaletteColor(name: "paper", hex: "#F6EAD7")
    /// Cards, fields, unselected chips, sheets.
    public static let card = FSPaletteColor(name: "card", hex: "#FAF1DE")
    /// Inset areas: tip boxes, progress troughs, the pressed state.
    public static let cardSunk = FSPaletteColor(name: "cardSunk", hex: "#EDE4D3")
    /// The primary button and the selected chip.
    public static let green = FSPaletteColor(name: "green", hex: "#47705A")
    /// Ready now, the vegetables tile, a selected swap.
    public static let greenWash = FSPaletteColor(name: "greenWash", hex: "#DCE4C4")
    /// Expiring, the expiry alert banner.
    public static let coralWash = FSPaletteColor(name: "coralWash", hex: "#F8D8CB")
    /// Almost ready, the low-stock tile.
    public static let amberWash = FSPaletteColor(name: "amberWash", hex: "#FBE6C7")
    /// Smart swap, the dairy tile.
    public static let blueWash = FSPaletteColor(name: "blueWash", hex: "#DAE9EC")

    // MARK: Text

    /// Every main text.
    public static let ink = FSPaletteColor(name: "ink", hex: "#282E28")
    /// Metadata, helper text, placeholders.
    public static let inkSoft = FSPaletteColor(name: "inkSoft", hex: "#6B604F")
    /// The wordmark, the tagline, link buttons, text on `greenWash`.
    public static let greenDeep = FSPaletteColor(name: "greenDeep", hex: "#2E6A4F")
    /// Expiry and missing-ingredient text, text on `coralWash`.
    public static let coralText = FSPaletteColor(name: "coralText", hex: "#9E4033")
    /// Almost-ready and swap helper text, text on `amberWash`.
    public static let amberText = FSPaletteColor(name: "amberText", hex: "#8A5A14")
    /// The Smart swap label, text on `blueWash`.
    public static let blueText = FSPaletteColor(name: "blueText", hex: "#3A6680")
    /// The label on `green`.
    public static let onGreen = FSPaletteColor(name: "onGreen", hex: "#FBF4E5")

    // MARK: Lines

    /// Borders of fields, secondary buttons, anything the person must find.
    public static let lineStrong = FSPaletteColor(name: "lineStrong", hex: "#827460")
    /// Card outlines, dividers, unselected chip outlines; decoration only.
    public static let lineSoft = FSPaletteColor(name: "lineSoft", hex: "#BFB19A")
    /// The outline of the primary button and the selected chip.
    public static let greenStroke = FSPaletteColor(name: "greenStroke", hex: "#2E6A4F")

    // MARK: Decorative fills

    public static let peach = FSPaletteColor(name: "peach", hex: "#F8DCC4")
    public static let orange = FSPaletteColor(name: "orange", hex: "#E7A34D")
    public static let yellow = FSPaletteColor(name: "yellow", hex: "#F4CE83")
    public static let lavender = FSPaletteColor(name: "lavender", hex: "#DFDAE9")
    public static let greenPale = FSPaletteColor(name: "greenPale", hex: "#EAF0DC")

    /// Every colour of the file, in its order: surfaces, decorative fills, text, lines.
    public static let all: [FSPaletteColor] = [
        paper, card, cardSunk, green, greenWash, coralWash, amberWash, blueWash,
        peach, orange, yellow, lavender, greenPale,
        ink, inkSoft, greenDeep, coralText, amberText, blueText, onGreen,
        lineStrong, lineSoft, greenStroke,
    ]

    // MARK: The variants of COLOUR.md §3

    /// The one place that names a text and surface pair (`COLOUR.md` §3).
    /// `plain` is not here: it uses one of three surfaces with two texts.
    public enum Variant: String, Sendable, CaseIterable {
        case expiring, almostReady, swap, ready, primary

        public var surface: FSPaletteColor {
            switch self {
            case .expiring: FSPalette.coralWash
            case .almostReady: FSPalette.amberWash
            case .swap: FSPalette.blueWash
            case .ready: FSPalette.greenWash
            case .primary: FSPalette.green
            }
        }

        public var text: FSPaletteColor {
            switch self {
            case .expiring: FSPalette.coralText
            case .almostReady: FSPalette.amberText
            case .swap: FSPalette.blueText
            case .ready: FSPalette.greenDeep
            case .primary: FSPalette.onGreen
            }
        }
    }

    // MARK: Increase Contrast

    /// `inkSoft` becomes `ink` when Increase Contrast is on (`COLOUR.md` rule 4).
    public static func text(_ token: FSPaletteColor, increasedContrast: Bool) -> FSPaletteColor {
        increasedContrast && token == inkSoft ? ink : token
    }

    /// `lineSoft` becomes `lineStrong` when Increase Contrast is on (`COLOUR.md` rule 4).
    public static func line(_ token: FSPaletteColor, increasedContrast: Bool) -> FSPaletteColor {
        increasedContrast && token == lineSoft ? lineStrong : token
    }
}
