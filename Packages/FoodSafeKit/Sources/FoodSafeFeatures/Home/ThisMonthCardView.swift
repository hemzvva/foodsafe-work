import FoodSafeCore
import SwiftUI

/// S-17 This month: the two numbers of B-18 for the calendar month of now and
/// the kind line. It is a card of S-02 with no action (R-17-1, D-17-1).
public struct ThisMonthCardView: View {
    private let tally: MonthTally
    private let note: String?

    @Environment(\.fsReduceMotion) private var reduceMotion
    @State private var shownUsed = 0
    @State private var shownThrown = 0

    public init(tally: MonthTally, note: String?) {
        self.tally = tally
        self.note = note
    }

    public var body: some View {
        FSCard(tilt: FSTilt.cardAndRow(0)) {
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.three) {
                FSText(Copy.s17.title, .itemTitle)
                    .fsIdentifier(FSID.S17.title)
                HStack(alignment: .top, spacing: FSSpace.Rhythm.six) {
                    stat(Copy.s17.usedLabel, value: used, id: FSID.S17.used)
                    stat(Copy.s17.thrownLabel, value: thrown, id: FSID.S17.thrown)
                    Spacer(minLength: 0)
                }
                if let note {
                    FSText(note, .metadata, tint: FSPalette.inkSoft)
                        .fsIdentifier(FSID.S17.note)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .onAppear { roll() }
    }

    private var used: Int {
        reduceMotion ? tally.usedInTime : shownUsed
    }

    private var thrown: Int {
        reduceMotion ? tally.thrownAway : shownThrown
    }

    private func stat(_ label: String, value: Int, id: FSAccessibilityID) -> some View {
        VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
            FSText("\(value)", .amountDisplay)
                .contentTransition(.numericText())
                .fsMotion(.slow, value: value)
            FSText(label, .metadata, tint: FSPalette.inkSoft)
        }
        .accessibilityElement(children: .combine)
        .fsIdentifier(id)
    }

    /// M-13: the counts roll up from zero once when the card first appears;
    /// under Reduce Motion they appear at their value.
    private func roll() {
        guard !reduceMotion else { return }
        withAnimation(FSMotion.animation(.slow, reduceMotion: false)) {
            shownUsed = tally.usedInTime
            shownThrown = tally.thrownAway
        }
    }
}
