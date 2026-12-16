import SwiftUI

/// S-18 Data problem: a plain explanation, one more try and a report
/// (SURFACE-SPECS S-18, D-X-74, D-18-1).
public struct DataProblemView: View {
    private let model: DataProblemModel

    @AccessibilityFocusState private var titleFocused: Bool

    public init(model: DataProblemModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            FSPaperBackground()
            ScrollView {
                VStack(spacing: FSSpace.Rhythm.six) {
                    ArtImageView(model.art)
                        .frame(maxWidth: FSArtDisplay.spotMax)
                        .fsIdentifier(FSID.S18.art)
                    FSTiltText(model.title, .screenTitle, angle: FSTilt.screenTitle(2))
                        .multilineTextAlignment(.center)
                        .fsIdentifier(FSID.S18.title)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityFocused($titleFocused)
                    FSText(model.body, .reading)
                        .multilineTextAlignment(.center)
                        .fsIdentifier(FSID.S18.body)
                    if model.retryFailed {
                        FSText(Copy.s18.still, .body, tint: FSPalette.inkSoft)
                            .multilineTextAlignment(.center)
                            .fsIdentifier(FSID.S18.still)
                            .fsTransition(.fade)
                    }
                    VStack(spacing: FSSpace.Rhythm.three) {
                        retryButton
                        Button(Copy.s18.report) {
                            model.reportProblem()
                        }
                        .buttonStyle(.fsSecondary)
                        .fsIdentifier(FSID.S18.report)
                    }
                    .padding(.top, FSSpace.Rhythm.two)
                }
                .padding(FSSpace.inset)
                .frame(maxWidth: .infinity)
            }
        }
        .fsMotion(.fade, value: model.retryFailed)
        .onAppear { titleFocused = true }
        .onChange(of: model.retryFailed) { _, failed in
            if failed { titleFocused = true }
        }
    }

    private var retryButton: some View {
        Button {
            Task { await model.tryAgain() }
        } label: {
            HStack(spacing: FSSpace.Rhythm.two) {
                if model.isRetrying {
                    ProgressView()
                        .tint(FSPalette.onGreen.color)
                }
                FSText(Copy.s18.retry, .button, tint: FSPalette.onGreen)
            }
        }
        .buttonStyle(.fsPrimary)
        .disabled(model.isRetrying)
        .fsIdentifier(FSID.S18.retry)
    }
}
