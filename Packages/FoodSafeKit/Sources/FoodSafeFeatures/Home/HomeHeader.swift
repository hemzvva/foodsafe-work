import SwiftUI

/// The header of S-02: the page title, the heart that opens the saved recipes
/// and the gear that opens Settings (N-02, N-07, D-02-2, D-X-78). At the
/// accessibility sizes the buttons take their own line so the title keeps the
/// full width (ACCESSIBILITY §1 rule 2).
struct HomeHeader: View {
    let model: HomeModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.three) {
                    title
                    HStack(spacing: FSSpace.Rhythm.three) {
                        savedButton
                        settingsButton
                        Spacer(minLength: 0)
                    }
                }
            } else {
                HStack(alignment: .center, spacing: FSSpace.Rhythm.three) {
                    title
                    Spacer(minLength: 0)
                    savedButton
                    settingsButton
                }
            }
        }
    }

    private var title: some View {
        FSTiltText(Copy.s02.title, .screenTitle, angle: FSTilt.screenTitle(1))
            .fsIdentifier(FSID.S02.title)
            .accessibilityAddTraits(.isHeader)
    }

    private var savedButton: some View {
        iconButton(.heart, label: Copy.s02.savedLabel, id: FSID.S02.saved) {
            model.openSaved()
        }
    }

    private var settingsButton: some View {
        iconButton(.gear, label: Copy.s02.settingsLabel, id: FSID.S02.settings) {
            model.openSettings()
        }
    }

    private func iconButton(
        _ kind: FSMarkKind,
        label: String,
        id: FSAccessibilityID,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            FSMark(kind)
                .frame(minWidth: FSMetric.iconButtonTap, minHeight: FSMetric.iconButtonTap)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .fsIdentifier(id)
    }
}
