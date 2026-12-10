import SwiftUI

/// The empty state of a surface: a picture from the art set, a title, a
/// sentence and an optional way forward (`SURFACE-SPECS.md` §2.2). The picture
/// is decorative and the text says everything.
public struct FSEmptyState: View {
    private let spot: String
    private let title: String
    private let message: String
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        spot: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.spot = spot
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: FSSpace.Rhythm.five) {
            ArtImageView(.spot(spot))
                .frame(maxWidth: FSArtDisplay.spotMax)
            FSText(title, .sectionTitle)
                .multilineTextAlignment(.center)
            FSText(message, .reading)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.fsPrimary)
                    .padding(.top, FSSpace.Rhythm.two)
            }
        }
        .padding(FSSpace.inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
