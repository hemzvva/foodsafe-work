import SwiftUI

/// The S-15 sheet until T-14 builds the picker: its title and its way out.
/// The sheet is a real surface, not an inert control (N-03, D-X-79).
struct AddPickerPlaceholder: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                FSPaperBackground()
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.five) {
                    FSTiltText(Copy.s15.title, .screenTitle, angle: FSTilt.screenTitle(5))
                        .fsIdentifier(FSID.S15.title)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                }
                .padding(FSSpace.inset)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Copy.s15.done) {
                        dismiss()
                    }
                    .fsIdentifier(FSID.S15.done)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
