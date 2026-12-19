import SwiftUI

/// S-02 Home: the overview of the kitchen and the way into the rest
/// (`01-PRODUCT/SURFACE-SPECS.md` S-02).
///
/// The blocks and their order are R-02-1's: the header, the cooking card, the
/// heading, the banner or the calm card, the three cards, cook next and the
/// month. The screen keeps no number of its own: every one comes from the
/// model, which asks Core (CODING-STANDARDS rule 7).
public struct HomeView: View {
    private let model: HomeModel

    @State private var appeared = false
    @State private var hasRisen = false

    public init(model: HomeModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            FSPaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.five) {
                    HomeHeader(model: model)
                    if let errorText = model.errorText {
                        FSText(errorText, .body, tint: FSPalette.coralText)
                    }
                    if model.isEmpty, model.errorText == nil {
                        empty
                    } else {
                        blocks
                    }
                }
                .padding(FSSpace.inset)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
        }
        .safeAreaInset(edge: .bottom, alignment: .trailing) {
            addButton
        }
        .sheet(isPresented: addPresented) {
            AddPickerPlaceholder()
        }
        .onAppear {
            model.appeared()
            rise()
        }
        .task { await tickLoop() }
    }

    // MARK: - The blocks of R-02-1

    @ViewBuilder
    private var blocks: some View {
        if let cooking = model.cookingNow {
            HomeCookingNowCard(card: cooking, position: 0) { model.openCooking() }
                .homeRise(appeared, index: 0)
        }
        overviewHeading
            .homeRise(appeared, index: 1)
        if let banner = model.banner {
            HomeBannerView(banner: banner, hasNewAlert: model.hasNewAlert) { model.openBanner() }
                .homeRise(appeared, index: 2)
        } else if !model.isEmpty {
            HomeCalmView()
                .homeRise(appeared, index: 2)
        }
        ForEach(Array(model.cards.enumerated()), id: \.element.id) { offset, card in
            HomeCountCard(card: card, position: offset + 1) { model.openCard(card) }
                .homeRise(appeared, index: 3 + offset)
        }
        if let cookNext = model.cookNext {
            HomeCookNextCard(card: cookNext, position: 4) { model.openCookNext() }
                .homeRise(appeared, index: 6)
        }
        if let month = model.month {
            ThisMonthCardView(tally: month, note: model.monthNote)
                .fsIdentifier(FSID.S02.month)
                .homeRise(appeared, index: 7)
        }
    }

    private var overviewHeading: some View {
        HStack(spacing: FSSpace.Rhythm.two) {
            FSTiltText(Copy.s02.overview, .sectionTitle, angle: FSTilt.sectionHeading(0))
                .fsIdentifier(FSID.S02.overviewHeading)
                .accessibilityAddTraits(.isHeader)
            FSMark(.sparkle, tint: FSPalette.orange, size: FSSpace.Rhythm.five)
                .fsIdentifier(FSID.S02.art)
            Spacer(minLength: 0)
        }
    }

    /// E-01: a kitchen with no row.
    private var empty: some View {
        FSEmptyState(
            spot: "empty-kitchen",
            title: Copy.s02.emptyTitle,
            message: Copy.s02.emptyMessage,
            actionTitle: Copy.s02.emptyAction
        ) {
            model.presentAdd()
        }
        .fsIdentifier(FSID.S02.empty)
    }

    /// The round plus of N-03, above the tab bar.
    private var addButton: some View {
        Button {
            model.presentAdd()
        } label: {
            FSMark(.plus, tint: FSPalette.onGreen, size: FSSpace.Rhythm.six)
                .frame(width: FSMetric.addButton, height: FSMetric.addButton)
                .background { Circle().fill(FSPalette.green.color) }
                .overlay {
                    Circle().strokeBorder(FSPalette.greenStroke.color, lineWidth: FSStroke.hair)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Copy.s02.addLabel)
        .fsIdentifier(FSID.S02.add)
        .padding(.trailing, FSMetric.addButtonInset)
        .padding(.bottom, FSMetric.addButtonAboveTabBar)
    }

    // MARK: - Motion

    /// M-04: only the first appearance of a launch rises; a later one is
    /// already settled.
    private func rise() {
        guard !hasRisen else { return }
        hasRisen = true
        appeared = true
    }

    /// R-02-5: the cooking card's countdown is refreshed every second while it
    /// is on screen; the model reads the time from its clock.
    private func tickLoop() async {
        while !Task.isCancelled {
            do {
                try await Task.sleep(for: .seconds(1))
            } catch {
                return
            }
            model.tick()
        }
    }

    private var addPresented: Binding<Bool> {
        Binding(
            get: { model.isAddPresented },
            set: { shown in
                if shown {
                    model.presentAdd()
                } else {
                    model.dismissAdd()
                }
            }
        )
    }
}
