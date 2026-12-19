import SwiftUI

/// S-12 Use First: the rows that need to be used now, a quick way to say one
/// is used, and the way into the recipes (`01-PRODUCT/SURFACE-SPECS.md` S-12).
///
/// The header and the rows come from the model; the Undo bar of R-00-5 sits
/// above the tab bar and is held while VoiceOver runs (D-X-80).
public struct UseFirstView: View {
    private let model: UseFirstModel

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    public init(model: UseFirstModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            FSPaperBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.five) {
                    FSTiltText(Copy.s12.title, .screenTitle, angle: FSTilt.screenTitle(11))
                        .fsIdentifier(FSID.S12.title)
                        .accessibilityAddTraits(.isHeader)
                    header
                    if let errorText = model.errorText {
                        FSText(errorText, .body, tint: FSPalette.coralText)
                    }
                    if model.rows.isEmpty {
                        allClear
                    } else {
                        ForEach(Array(model.rows.enumerated()), id: \.element.id) { offset, alert in
                            UseFirstRow(
                                alert: alert,
                                position: offset,
                                markUsed: { model.markUsed(alert.row) },
                                throwAway: { model.throwAway(alert.row) }
                            )
                        }
                    }
                    tips
                }
                .padding(FSSpace.inset)
                .padding(.bottom, FSSpace.Rhythm.seven)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
        }
        .safeAreaInset(edge: .bottom) {
            if let undo = model.undo {
                FSUndoBar(message: undo.message) {
                    model.undoRemoval()
                }
                .padding(.horizontal, FSSpace.inset)
                .padding(.bottom, FSSpace.Rhythm.two)
            }
        }
        .onAppear {
            model.keepsUndoForVoiceOver = voiceOver
            model.appeared()
        }
        .onChange(of: voiceOver) { _, value in
            model.keepsUndoForVoiceOver = value
        }
        .onDisappear {
            model.leaveSurface()
        }
        .task(id: model.undo?.id) { await sweepLoop() }
    }

    private var header: some View {
        HStack(spacing: FSSpace.Rhythm.three) {
            ArtImageView(.spot("bell"))
                .frame(width: FSMetric.iconButtonDrawn, height: FSMetric.iconButtonDrawn)
            FSText(model.headerText, .itemTitle, tint: FSPalette.coralText)
            Spacer(minLength: 0)
        }
        .padding(FSSpace.Rhythm.four)
        .frame(maxWidth: .infinity, minHeight: FSMetric.alertBannerMinHeight, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                .fill(FSPalette.coralWash.color)
        }
        .overlay {
            RoundedRectangle(cornerRadius: FSRadius.card, style: .continuous)
                .strokeBorder(FSPalette.lineSoft.color, lineWidth: FSStroke.card)
        }
        .accessibilityElement(children: .combine)
        .fsIdentifier(FSID.S12.header)
    }

    /// E-05a.
    private var allClear: some View {
        FSEmptyState(
            spot: "done",
            title: Copy.s12.allClearTitle,
            message: Copy.s12.allClearMessage
        )
        .fsIdentifier(FSID.S12.allClear)
    }

    private var tips: some View {
        FSCard(id: FSID.S12.tips, tilt: FSTilt.cardAndRow(1)) {
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.two) {
                HStack(spacing: FSSpace.Rhythm.three) {
                    ArtImageView(.spot("tips"))
                        .frame(width: FSMetric.iconButtonDrawn, height: FSMetric.iconButtonDrawn)
                    FSText(Copy.s12.tipsTitle, .sectionTitle)
                }
                FSText(Copy.s12.tipsCopy, .body)
                Button(Copy.s12.findRecipes) {
                    model.findRecipes()
                }
                .buttonStyle(.fsText)
                .fsIdentifier(FSID.S12.findRecipes)
            }
        }
    }

    /// R-00-5: the bar goes after its six seconds unless VoiceOver holds it.
    private func sweepLoop() async {
        while !Task.isCancelled, model.undo != nil {
            do {
                try await Task.sleep(for: .seconds(1))
            } catch {
                return
            }
            model.sweep()
        }
    }
}
