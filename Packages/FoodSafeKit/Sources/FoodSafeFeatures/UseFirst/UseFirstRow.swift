import FoodSafeCore
import SwiftUI

/// One row of S-12: its picture, its name and detail text, and the circle that
/// marks it used up (R-12-2, R-12-3, D-12-3). The name and the detail are one
/// VoiceOver element that carries the row's two custom actions
/// (ACCESSIBILITY §2 rule 3).
struct UseFirstRow: View {
    let alert: UseFirstModel.AlertRow
    let position: Int
    let markUsed: () -> Void
    let throwAway: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        FSRow(position: position, minHeight: FSMetric.priorityRowMinHeight) {
            if dynamicTypeSize.isAccessibilitySize {
                // At the largest sizes the detail gets the full width so the
                // row stays short (ACCESSIBILITY §1 rule 2).
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.two) {
                    HStack(spacing: FSSpace.Rhythm.three) {
                        art
                        FSText(alert.row.name, .itemTitle)
                        Spacer(minLength: 0)
                        check
                    }
                    FSText(alert.detailText, .metadata)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAction(named: Copy.usedUp) { markUsed() }
                        .accessibilityAction(named: Copy.thrownAway) { throwAway() }
                }
            } else {
                HStack(spacing: FSSpace.Rhythm.three) {
                    art
                    texts
                    Spacer(minLength: 0)
                    check
                }
            }
        }
    }

    private var art: some View {
        ArtImageView(subject)
            .frame(width: FSMetric.inventoryRowArt, height: FSMetric.inventoryRowArt)
    }

    private var subject: ArtSubject {
        guard let ingredientId = alert.row.ingredientId, let category = alert.category else {
            return .customIngredient
        }
        return .ingredient(id: ingredientId, category: category)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
            FSText(alert.row.name, .itemTitle)
            FSText(alert.detailText, .metadata)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: Copy.usedUp) { markUsed() }
        .accessibilityAction(named: Copy.thrownAway) { throwAway() }
        .fsIdentifier(FSID.S12.row)
    }

    private var check: some View {
        Button(action: markUsed) {
            ZStack {
                Circle()
                    .strokeBorder(FSPalette.lineStrong.color, lineWidth: FSStroke.card)
                FSCheckmark()
                    .stroke(
                        FSPalette.greenDeep.color,
                        style: StrokeStyle(lineWidth: FSStroke.card, lineCap: .round, lineJoin: .round)
                    )
                    .padding(FSSpace.Rhythm.one)
            }
            .frame(width: FSMetric.checkboxDrawn, height: FSMetric.checkboxDrawn)
            .frame(minWidth: FSMetric.checkboxTap, minHeight: FSMetric.checkboxTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Copy.s12.checkLabel(alert.row.name))
        .fsIdentifier(FSID.S12.check)
    }
}
