import SwiftUI

/// S-01 Welcome: the brand moment of a new install and its one button
/// (SURFACE-SPECS S-01, D-01-1).
///
/// The picture settles in and the words follow (M-01); with Reduce Motion
/// everything appears with a cross-fade and no travel. Every text scales with
/// Dynamic Type, and the button stays at the bottom at every size.
public struct WelcomeView: View {
    private let model: WelcomeModel

    @Environment(\.fsReduceMotion) private var reduceMotion
    @State private var appeared = false

    public init(model: WelcomeModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            FSPaperBackground()
            ScrollView {
                VStack(spacing: FSSpace.Rhythm.six) {
                    ArtImageView(.spot("welcome"))
                        .frame(maxWidth: FSArtDisplay.spotMax)
                        .fsIdentifier(FSID.S01.art)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: reduceMotion || appeared ? 0 : FSSpace.Rhythm.five)
                        .animation(reveal(.slow), value: appeared)
                    FSTiltText(
                        Copy.s01.wordmark,
                        .wordmarkHero,
                        angle: FSTilt.welcomeWordmark,
                        tint: FSPalette.greenDeep
                    )
                    .fsIdentifier(FSID.S01.wordmark)
                    .opacity(appeared ? 1 : 0)
                    .animation(reveal(.quick, delay: delay), value: appeared)
                    VStack(spacing: FSSpace.Rhythm.one) {
                        ForEach(Copy.s01.tagline, id: \.self) { line in
                            FSText(line, .reading, tint: FSPalette.greenDeep)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .fsIdentifier(FSID.S01.tagline)
                    .opacity(appeared ? 1 : 0)
                    .animation(reveal(.quick, delay: delay), value: appeared)
                    VStack(spacing: FSSpace.Rhythm.one) {
                        ForEach(Copy.s01.promise, id: \.self) { line in
                            FSText(line, .reading, tint: FSPalette.inkSoft)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .fsIdentifier(FSID.S01.promise)
                    .opacity(appeared ? 1 : 0)
                    .animation(reveal(.quick, delay: delay), value: appeared)
                    Spacer(minLength: FSSpace.Rhythm.seven)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, FSSpace.insetWelcome)
                .padding(.top, FSSpace.Rhythm.seven)
            }
        }
        .safeAreaInset(edge: .bottom) {
            footer
        }
        .onAppear { appeared = true }
    }

    private var footer: some View {
        VStack(spacing: FSSpace.Rhythm.three) {
            if let errorText = model.errorText {
                FSText(errorText, .body, tint: FSPalette.coralText)
                    .multilineTextAlignment(.center)
            }
            Button(Copy.s01.getStarted) {
                Task { await model.getStarted() }
            }
            .buttonStyle(.fsPrimary)
            .fsIdentifier(FSID.S01.getStarted)
            .opacity(appeared ? 1 : 0)
            .animation(reveal(.quick, delay: delay), value: appeared)
        }
        .padding(.horizontal, FSSpace.insetWelcome)
        .padding(.bottom, FSSpace.Rhythm.four)
    }

    /// The words follow the picture by a beat (M-01).
    private var delay: Double {
        FSMotionToken.slow.duration
    }

    /// A motion token at the current Reduce Motion setting; no delay when the
    /// movement is already a cross-fade.
    private func reveal(_ token: FSMotionToken, delay: Double = 0) -> Animation? {
        guard let animation = FSMotion.animation(token, reduceMotion: reduceMotion) else { return nil }
        return reduceMotion ? animation : animation.delay(delay)
    }
}
