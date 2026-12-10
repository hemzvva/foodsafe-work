import Testing
import UIKit
@testable import FoodSafe

/// The five fonts of `02-DESIGN/TYPOGRAPHY.md` §1, registered by the app bundle.
/// SwiftUI falls back to the system font without an error when a name is wrong,
/// so this is the only test that catches a wrong PostScript name (TY-12).
@Suite("Font registration")
struct FontRegistrationTests {
    /// The PostScript name and the line-height ratio measured in the fonts
    /// manifest (`TYPOGRAPHY.md` §1), checked to 2 percent.
    private static let fonts: [(name: String, lineHeight: Double)] = [
        ("PatrickHand-Regular", 1.354),
        ("CaveatBrush-Regular", 1.260),
        ("Kalam-Light", 1.594),
        ("Kalam-Regular", 1.594),
        ("Kalam-Bold", 1.594),
    ]

    @Test("TYPOGRAPHY §1 the five fonts resolve and their line box matches the manifest")
    func theFiveFonts() {
        for entry in Self.fonts {
            let font = UIFont(name: entry.name, size: 100)
            #expect(font != nil, "\(entry.name)")
            guard let font else { continue }
            let ratio = Double(font.lineHeight / font.pointSize)
            #expect(abs(ratio - entry.lineHeight) / entry.lineHeight <= 0.02, "\(entry.name): \(ratio)")
        }
    }
}
