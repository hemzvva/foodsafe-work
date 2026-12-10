import SwiftUI

/// The Undo bar of R-00-5: a message, the button `Undo`, and a rise from the
/// bottom edge (M-16). It is announced when it appears. How long it stays
/// (6 seconds, or until used while VoiceOver runs, D-X-80) belongs to the
/// surface's model, which owns the clock; this view only draws and announces.
public struct FSUndoBar: View {
    private let message: String
    private let onUndo: () -> Void

    @Environment(\.haptics) private var haptics

    public init(message: String, onUndo: @escaping () -> Void) {
        self.message = message
        self.onUndo = onUndo
    }

    public var body: some View {
        HStack(spacing: FSSpace.Rhythm.three) {
            FSText(message, .body)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(Copy.undo) {
                haptics.play(.success)
                onUndo()
            }
            .buttonStyle(.fsText)
        }
        .padding(.horizontal, FSSpace.Rhythm.four)
        .padding(.vertical, FSSpace.Rhythm.two)
        .frame(minHeight: FSMetric.alertBannerMinHeight)
        .background {
            RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                .fill(FSPalette.card.color)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                .strokeBorder(FSPalette.lineStrong.color, lineWidth: FSStroke.hair)
        }
        .fsTransition(.standard)
        .onAppear {
            AccessibilityNotification.Announcement(message).post()
        }
        .accessibilityElement(children: .contain)
    }
}

/// The toast of R-00-6: a short message at the bottom for 2.5 seconds,
/// announced when it appears. The surface's model owns the timing.
public struct FSToast: View {
    private let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var body: some View {
        FSText(message, .body, tint: FSPalette.onGreen)
            .padding(.horizontal, FSSpace.Rhythm.five)
            .padding(.vertical, FSSpace.Rhythm.two)
            .frame(minHeight: FSMetric.statusPillMinHeight)
            .background {
                Capsule().fill(FSPalette.green.color)
            }
            .fsTransition(.standard)
            .onAppear {
                AccessibilityNotification.Announcement(message).post()
            }
    }
}
