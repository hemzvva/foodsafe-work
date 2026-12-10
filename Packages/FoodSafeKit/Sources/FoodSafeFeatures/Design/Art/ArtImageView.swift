import SwiftUI

/// A picture of the art set, resolved through `ArtLoader` and hidden from
/// VoiceOver: all art is decorative and never carries information that the
/// text does not (`ART-README.md` §3 rule 5).
public struct ArtImageView: View {
    private let subject: ArtSubject
    private let onMissing: ((ArtResolution) -> Void)?

    /// - Parameters:
    ///   - subject: what the picture is for, with its fallback context.
    ///   - onMissing: called when no file at all was found, so the surface can
    ///     report `state.invalid`; the view still draws a paper disc.
    public init(_ subject: ArtSubject, onMissing: ((ArtResolution) -> Void)? = nil) {
        self.subject = subject
        self.onMissing = onMissing
    }

    public var body: some View {
        let resolution = ArtLoader.resolve(subject)
        if let image = ArtLoader.url(of: resolution).flatMap(ArtLoader.image(at:)) {
            image
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
        } else {
            Circle()
                .fill(FSPalette.cardSunk.color)
                .overlay {
                    Circle().strokeBorder(FSPalette.lineSoft.color, lineWidth: FSStroke.hair)
                }
                .accessibilityHidden(true)
                .onAppear { onMissing?(resolution) }
        }
    }
}
