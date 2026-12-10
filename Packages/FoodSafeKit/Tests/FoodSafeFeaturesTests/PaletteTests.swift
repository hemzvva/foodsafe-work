import Foundation
import Testing
import FoodSafeFeatures

/// WCAG 2 contrast, written here from the definition so that the test does not
/// check the palette with the palette's own helper.
enum Contrast {
    static func channels(_ hex: String) -> (Double, Double, Double) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        var value: UInt64 = 0
        for scalar in digits.unicodeScalars {
            value = value * 16 + UInt64(Character(scalar).hexDigitValue ?? 0)
        }
        return (
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }

    static func luminance(_ hex: String) -> Double {
        let (red, green, blue) = channels(hex)
        func linear(_ channel: Double) -> Double {
            channel <= 0.03928 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    static func ratio(_ first: String, _ second: String) -> Double {
        let a = luminance(first)
        let b = luminance(second)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
}

@Suite("COLOUR tokens and contrast")
struct PaletteTests {
    private func root() throws -> [String: Any] {
        let data = try KitFiles.data("02-DESIGN/tokens.json")
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    private func hexes() throws -> [String: String] {
        let file = try root()
        var expected: [String: String] = [:]
        for group in ["surfaces", "decorative_fills", "text", "lines"] {
            let values = try #require(file[group] as? [String: String])
            for (name, hex) in values {
                expected[name] = hex.uppercased()
            }
        }
        return expected
    }

    @Test("COLOUR every colour constant equals tokens.json")
    func everyColourEqualsTheFile() throws {
        let expected = try hexes()
        #expect(Set(expected.keys) == Set(FSPalette.all.map(\.name)))
        for colour in FSPalette.all {
            #expect(colour.hex == expected[colour.name], "\(colour.name)")
        }
    }

    @Test("COLOUR every allowed text pair is at least 4.5 and matches its documented ratio")
    func allowedPairs() throws {
        let file = try root()
        let pairs = try #require(file["allowed_text_pairs"] as? [[Any]])
        let hexes = try hexes()
        #expect(!pairs.isEmpty)
        for pair in pairs {
            let text = try #require(pair.first as? String)
            let surface = try #require(pair.dropFirst().first as? String)
            let documented = try #require(pair.dropFirst(2).first as? Double)
            let first = try #require(hexes[text])
            let second = try #require(hexes[surface])
            let ratio = Contrast.ratio(first, second)
            #expect(ratio >= 4.5, "\(text) on \(surface)")
            #expect(abs(ratio - documented) <= 0.01, "\(text) on \(surface): \(ratio) vs \(documented)")
        }
    }

    @Test("COLOUR every variant is an allowed pair of at least 4.5")
    func variants() throws {
        let file = try root()
        let pairs = try #require(file["allowed_text_pairs"] as? [[Any]])
        let allowed = Set(pairs.compactMap { pair -> String? in
            guard let text = pair.first as? String, let surface = pair.dropFirst().first as? String else { return nil }
            return "\(text)/\(surface)"
        })
        for variant in FSPalette.Variant.allCases {
            let key = "\(variant.text.name)/\(variant.surface.name)"
            #expect(allowed.contains(key), "\(variant.rawValue): \(key)")
            #expect(variant.text.contrast(with: variant.surface) >= 4.5, "\(variant.rawValue)")
        }
    }

    @Test("COLOUR onGreen sits only on green and amberText never on greenWash or coralWash")
    func theTwoFollowingRules() {
        #expect(FSPalette.onGreen.contrast(with: FSPalette.green) >= 4.5)
        #expect(FSPalette.onGreen.contrast(with: FSPalette.greenWash) < 4.5)
        #expect(FSPalette.amberText.contrast(with: FSPalette.greenWash) < 4.5)
        #expect(FSPalette.amberText.contrast(with: FSPalette.coralWash) < 4.5)
    }

    @Test("COLOUR Increase Contrast maps inkSoft to ink and lineSoft to lineStrong")
    func increaseContrast() {
        #expect(FSPalette.text(FSPalette.inkSoft, increasedContrast: true) == FSPalette.ink)
        #expect(FSPalette.text(FSPalette.ink, increasedContrast: true) == FSPalette.ink)
        #expect(FSPalette.line(FSPalette.lineSoft, increasedContrast: true) == FSPalette.lineStrong)
        #expect(FSPalette.line(FSPalette.lineStrong, increasedContrast: true) == FSPalette.lineStrong)
    }
}
