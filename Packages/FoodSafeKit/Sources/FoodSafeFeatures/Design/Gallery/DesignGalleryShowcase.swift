#if DEBUG
import SwiftUI

/// The components of `DESIGN-SYSTEM.md` §3 in their states, for the gallery.
struct DesignGalleryShowcase: View {
    let tiltEnabled: Bool

    @State private var taps = 0
    @State private var chipSelected = true
    @State private var stepper = 3

    private func angle(_ value: Double) -> Double {
        tiltEnabled ? value : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: FSSpace.section) {
            colours
            type
            buttons
            chips
            badges
            rows
            card
            stepperSection
            bars
            empty
        }
    }

    private var colours: some View {
        section("Colours", order: 0) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: FSMetric.minimumTap * 2), spacing: FSSpace.Rhythm.three)], spacing: FSSpace.Rhythm.three) {
                ForEach(FSPalette.all, id: \.name) { colour in
                    VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                        RoundedRectangle(cornerRadius: FSRadius.input, style: .continuous)
                            .fill(colour.color)
                            .frame(height: FSMetric.minimumTap)
                            .overlay {
                                RoundedRectangle(cornerRadius: FSRadius.input, style: .continuous)
                                    .strokeBorder(FSPalette.lineSoft.color, lineWidth: FSStroke.hair)
                            }
                        FSText(colour.name, .caption)
                    }
                }
            }
        }
    }

    private var type: some View {
        section("Type roles", order: 1) {
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.two) {
                ForEach(FSTextRole.allCases, id: \.rawValue) { role in
                    HStack(alignment: .firstTextBaseline) {
                        FSText(role.rawValue, role)
                        Spacer()
                        FSText("\(Int(role.size)) pt", .caption)
                    }
                }
            }
        }
    }

    private var buttons: some View {
        section("Buttons", order: 0) {
            VStack(spacing: FSSpace.Rhythm.three) {
                Button("Primary") { taps += 1 }.buttonStyle(.fsPrimary)
                Button("Primary, disabled") { taps += 1 }.buttonStyle(.fsPrimary).disabled(true)
                Button("Secondary") { taps += 1 }.buttonStyle(.fsSecondary)
                Button("Secondary, disabled") { taps += 1 }.buttonStyle(.fsSecondary).disabled(true)
                Button("See all") { taps += 1 }.buttonStyle(.fsText)
                FSText("Taps: \(taps)", .metadata)
            }
            .tilt(angle(FSTilt.primaryButton), enabled: false)
        }
    }

    private var chips: some View {
        section("Chips", order: 1) {
            HStack(spacing: FSSpace.Rhythm.two) {
                ForEach(Array(["All", "Fridge", "Pantry", "Freezer"].enumerated()), id: \.offset) { item in
                    FSChip(
                        item.element,
                        isSelected: chipSelected && item.offset == 0,
                        item: item.offset,
                        action: { chipSelected.toggle() }
                    )
                }
                FSChip("Quiet", item: 4)
            }
        }
    }

    private var badges: some View {
        section("Badges", order: 0) {
            HStack(spacing: FSSpace.Rhythm.two) {
                ForEach(FSPalette.Variant.allCases, id: \.rawValue) { variant in
                    FSBadge(variant.rawValue, variant: variant)
                }
                FSBadge(.soon)
                FSBadge(.expired)
            }
        }
    }

    private var rows: some View {
        section("Rows", order: 1) {
            VStack(spacing: FSSpace.stack) {
                ForEach(0 ..< 2, id: \.self) { position in
                    FSRow(position: position, id: FSID.S04.row) {
                        ArtImageView(.ingredient(id: position == 0 ? "tomato" : "spinach", category: .vegetables))
                            .frame(width: FSMetric.inventoryRowArt, height: FSMetric.inventoryRowArt)
                        VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                            FSText(position == 0 ? "Tomatoes" : "Spinach", .itemTitle)
                            FSText("250 g · Fridge", .metadata)
                        }
                        Spacer()
                        FSBadge(position == 0 ? .soon : .expired)
                    }
                }
            }
        }
    }

    private var card: some View {
        section("Card", order: 0) {
            FSCard(tilt: angle(FSTilt.cardAndRow(2))) {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.two) {
                    FSText("Card title", .itemTitle)
                    FSText("A card takes content and a model value, never a rule.", .body)
                }
            }
        }
    }

    private var stepperSection: some View {
        section("Stepper", order: 1) {
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.three) {
                FSStepper(
                    amountText: "\(stepper) servings",
                    label: "Servings",
                    onDecrement: { stepper = max(1, stepper - 1) },
                    onIncrement: { stepper += 1 }
                )
                FSStepper(amountText: "1 serving", label: "Servings", onDecrement: nil, onIncrement: nil)
            }
        }
    }

    private var bars: some View {
        section("Undo and toast", order: 0) {
            VStack(spacing: FSSpace.Rhythm.three) {
                FSUndoBar(message: "Used up: Spinach") { taps += 1 }
                FSToast(Copy.kitchenUpdated)
                FSTimerText("03:41", spokenLabel: "3 minutes 41 seconds left")
            }
        }
    }

    private var empty: some View {
        section("Empty state", order: 1) {
            FSEmptyState(
                spot: "empty-kitchen",
                title: "Your kitchen is empty",
                message: "Add what you have. FoodSafe then shows what to use first and what you can cook.",
                actionTitle: "Add an ingredient"
            ) { taps += 1 }
        }
    }

    private func section<Content: View>(
        _ title: String,
        order: Int,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: FSSpace.Rhythm.three) {
            FSSectionHeader(title, order: order)
            content()
        }
    }
}

private extension View {
    /// Applies the tilt of the gallery's switch to a view that is not otherwise
    /// tilted, without changing its layout.
    func tilt(_ angle: Double, enabled: Bool) -> some View {
        rotationEffect(.degrees(enabled ? angle : 0))
    }
}
#endif
