import SwiftUI

/// The one text view of the app: a string in a role of `FSTextRole`, with the
/// face, size, Dynamic Type style, limit and line height that the role gives
/// (`02-DESIGN/TYPOGRAPHY.md`). A view never calls `Font.custom` itself.
public struct FSText: View {
    private let text: String
    private let role: FSTextRole
    private let tint: FSPaletteColor

    @Environment(\.legibilityWeight) private var legibilityWeight

    /// - Parameters:
    ///   - text: the text as it is shown; it is never localized here.
    ///   - role: the role of `TYPOGRAPHY.md` §3.
    ///   - tint: the colour of the text, a token of the palette.
    public init(_ text: String, _ role: FSTextRole, tint: FSPaletteColor = FSPalette.ink) {
        self.text = text
        self.role = role
        self.tint = tint
    }

    public var body: some View {
        let bold = legibilityWeight == .bold
        Text(verbatim: text)
            .font(role.font(boldText: bold))
            .foregroundStyle(FSLegibility.text(tint, face: role.face, boldText: bold).color)
            .modifier(FSTypeLimitModifier(limit: role.limit))
            .modifier(FSLineHeightModifier(multiple: role.lineHeightMultiple))
    }
}

/// Applies the cap or the floor of a role's scaling.
struct FSTypeLimitModifier: ViewModifier {
    let limit: FSTypeLimit

    func body(content: Content) -> some View {
        switch limit {
        case .none:
            content
        case let .capped(size):
            content.dynamicTypeSize(...size)
        case let .floor(size):
            content.dynamicTypeSize(size...)
        }
    }
}

/// TY-09: Kalam text is set at 1.25 times its point size. `lineHeight` exists
/// from iOS 26; on an older SDK the font's own line box is kept, so the package
/// still builds and tests there (the deployment target of the app is iOS 26.1).
struct FSLineHeightModifier: ViewModifier {
    let multiple: Double?

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if let multiple {
            content.lineHeight(.multiple(factor: multiple))
        } else {
            content
        }
        #else
        content
        #endif
    }
}
