import SwiftUI

/// The flat cream background of every screen (`COLOUR.md` rule 2). The paper
/// texture is off by default and is not drawn here: it may be used only after a
/// side-by-side with the flat version, at 0.35 opacity at most (`ART-README.md`
/// §5).
public struct FSPaperBackground: View {
    public init() {}

    public var body: some View {
        FSPalette.paper.color
            .ignoresSafeArea()
    }
}

extension View {
    /// Sets the identifier of an element, or adds nothing when there is none.
    @ViewBuilder
    public func fsIdentifier(_ id: FSAccessibilityID?) -> some View {
        if let id {
            accessibilityIdentifier(id.rawValue)
        } else {
            self
        }
    }
}
