import SwiftUI

/// The tilt shell of `DESIGN-SYSTEM.md` §4: the shell turns, the hit area does
/// not. Only the visible content gets the rotation; the tap area is the
/// unrotated frame, and at least 44 by 44 points for an interactive control.
public struct FSTiltShell<Content: View>: View {
    private let angle: Double
    private let interactive: Bool
    private let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - angle: the tilt in degrees, positive clockwise.
    ///   - interactive: reserves the 44 pt tap area of a control.
    ///   - content: what is drawn.
    public init(_ angle: Double, interactive: Bool = false, @ViewBuilder content: () -> Content) {
        self.angle = angle
        self.interactive = interactive
        self.content = content()
    }

    public var body: some View {
        ZStack {
            content.rotationEffect(.degrees(FSTilt.isEnabled(dynamicTypeSize) ? angle : 0))
        }
        .frame(
            minWidth: interactive ? FSMetric.minimumTap : nil,
            minHeight: interactive ? FSMetric.minimumTap : nil
        )
        .contentShape(Rectangle())
    }
}

/// A tilted text wrapper: the wrapper turns, the glyphs are not otherwise
/// touched. Only screen titles and section headings use it; body copy stays
/// level (`DESIGN-SYSTEM.md` §4 rule 3).
public struct FSTiltText: View {
    private let text: String
    private let role: FSTextRole
    private let angle: Double
    private let tint: FSPaletteColor

    public init(
        _ text: String,
        _ role: FSTextRole,
        angle: Double,
        tint: FSPaletteColor = FSPalette.ink
    ) {
        self.text = text
        self.role = role
        self.angle = angle
        self.tint = tint
    }

    public var body: some View {
        FSTiltShell(angle) {
            FSText(text, role, tint: tint)
        }
    }
}
