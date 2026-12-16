import SwiftUI

/// S-14 Starter picker: mark what the kitchen already has, and offer the daily
/// reminder once (SURFACE-SPECS S-14, D-14-1, D-14-2).
///
/// The list is a checklist of rows with the system switch: the element ids stay
/// `s14.tile-{ingredient}` and a row toggles on and off, as the spec asks, while
/// the native control keeps the screen readable at every Dynamic Type size.
public struct StarterView: View {
    private let model: StarterModel

    public init(model: StarterModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            FSPaperBackground()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: FSSpace.section) {
                        header
                        ForEach(model.sections.indices, id: \.self) { order in
                            let section = model.sections[order]
                            FSSectionHeader(
                                section.title,
                                order: order,
                                id: FSID.S14.section(section.category.rawValue)
                            )
                            VStack(spacing: FSSpace.stack) {
                                ForEach(section.tiles.indices, id: \.self) { index in
                                    StarterRow(tile: section.tiles[index], position: index) {
                                        model.toggle(section.tiles[index].ingredient.id)
                                    }
                                }
                            }
                        }
                        reminder
                    }
                    .padding(FSSpace.inset)
                }
                footer
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: FSSpace.Rhythm.three) {
            FSTiltText(Copy.s14.title, .screenTitle, angle: FSTilt.screenTitle(1))
                .fsIdentifier(FSID.S14.title)
                .accessibilityAddTraits(.isHeader)
            FSText(Copy.s14.subtitle, .body, tint: FSPalette.inkSoft)
                .fsIdentifier(FSID.S14.subtitle)
        }
    }

    private var reminder: some View {
        VStack(alignment: .leading, spacing: FSSpace.Rhythm.three) {
            FSRow(position: 0) {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                    FSText(Copy.s14.reminder, .itemTitle)
                    FSText(model.reminderLine, .metadata, tint: FSPalette.inkSoft)
                }
                Spacer(minLength: 0)
                Toggle(Copy.s14.reminder, isOn: reminderBinding)
                    .labelsHidden()
                    .tint(FSPalette.green.color)
                    .fsIdentifier(FSID.S14.reminder)
            }
            if let note = model.reminderNote {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.two) {
                    FSText(note, .metadata, tint: FSPalette.coralText)
                        .fsIdentifier(FSID.S14.reminderNote)
                    Button(Copy.openSettings) {
                        model.openSystemSettings()
                    }
                    .buttonStyle(.fsText)
                }
                .fsTransition(.fade)
            }
        }
        .fsMotion(.standard, value: model.reminderNote)
    }

    private var reminderBinding: Binding<Bool> {
        Binding(
            get: { model.reminderEnabled },
            set: { on in Task { await model.setReminder(on) } }
        )
    }

    private var footer: some View {
        VStack(spacing: FSSpace.Rhythm.three) {
            if let errorText = model.errorText {
                FSText(errorText, .body, tint: FSPalette.coralText)
                    .multilineTextAlignment(.center)
            }
            Button {
                Task { await model.add() }
            } label: {
                FSText(model.addTitle, .button, tint: FSPalette.onGreen)
                    .contentTransition(.numericText())
                    .fsMotion(.quick, value: model.selectedCount)
            }
            .buttonStyle(.fsPrimary)
            .disabled(model.selectedCount == 0 || model.isWorking)
            .fsIdentifier(FSID.S14.add)
            Button(Copy.s14.skip) {
                Task { await model.skip() }
            }
            .buttonStyle(.fsText)
            .disabled(model.isWorking)
            .fsIdentifier(FSID.S14.skip)
        }
        .padding(.horizontal, FSSpace.inset)
        .padding(.vertical, FSSpace.Rhythm.four)
        .background(FSPalette.paper.color)
    }
}

/// One starter ingredient: its art, its name and the switch that marks it
/// (M-02, H-01). The switch's element id is the spec's tile id.
private struct StarterRow: View {
    let tile: StarterModel.Tile
    let position: Int
    let action: () -> Void

    @Environment(\.haptics) private var haptics

    var body: some View {
        FSRow(position: position, minHeight: FSMetric.settingsRowMinHeight) {
            ArtImageView(.ingredient(id: tile.ingredient.id, category: tile.ingredient.category))
                .frame(maxHeight: FSMetric.iconButtonDrawn)
            FSText(tile.ingredient.name, .body)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Toggle(tile.ingredient.name, isOn: selection)
                .labelsHidden()
                .tint(FSPalette.green.color)
                .fsIdentifier(FSID.S14.tile(tile.ingredient.id))
        }
    }

    private var selection: Binding<Bool> {
        Binding(
            get: { tile.isSelected },
            set: { _ in
                haptics.play(.selection)
                action()
            }
        )
    }
}
