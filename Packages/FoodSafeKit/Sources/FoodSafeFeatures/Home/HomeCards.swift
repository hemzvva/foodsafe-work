import FoodSafeCore
import SwiftUI

/// The banner of S-02 and its calm twin: what needs attention, or the card
/// that says nothing does (R-02-2, E-05, R-02-8).
struct HomeBannerView: View {
    let banner: HomeModel.Banner
    let hasNewAlert: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                        countLine
                        FSText(banner.namesText, .metadata)
                    }
                } else {
                    HStack(alignment: .top, spacing: FSSpace.Rhythm.three) {
                        ArtImageView(.spot("bell"))
                            .frame(width: FSMetric.iconButtonDrawn, height: FSMetric.iconButtonDrawn)
                        VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                            FSText(banner.countText, .itemTitle, tint: FSPalette.coralText)
                            FSText(banner.namesText, .metadata)
                        }
                        Spacer(minLength: 0)
                        trailing
                    }
                }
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
            .contentShape(Rectangle())
        }
        .buttonStyle(.fsPlainPress)
        .accessibilityHint(Copy.s02.bannerHint)
        .fsIdentifier(FSID.S02.banner)
    }

    private var countLine: some View {
        HStack(spacing: FSSpace.Rhythm.three) {
            ArtImageView(.spot("bell"))
                .frame(width: FSMetric.iconButtonDrawn, height: FSMetric.iconButtonDrawn)
            FSText(banner.countText, .itemTitle, tint: FSPalette.coralText)
            Spacer(minLength: 0)
            trailing
        }
    }

    private var trailing: some View {
        VStack(spacing: FSSpace.Rhythm.two) {
            if hasNewAlert {
                AttentionDot()
            }
            FSMark(.chevron, tint: FSPalette.coralText, size: FSSpace.Rhythm.four)
        }
    }
}

/// E-05: rows exist and none needs attention. Not a button (R-00-4).
struct HomeCalmView: View {
    var body: some View {
        FSCard(id: FSID.S02.calm, tilt: FSTilt.cardAndRow(0)) {
            HStack(spacing: FSSpace.Rhythm.three) {
                ArtImageView(.spot("done"))
                    .frame(width: FSMetric.iconButtonDrawn, height: FSMetric.iconButtonDrawn)
                FSText(Copy.s02.calm, .body)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// One of the three count cards. Above zero it is a button that opens
/// Inventory with its filter; at zero it is quiet: no chevron, no pressed
/// state, and VoiceOver does not announce a button (R-02-3, D-X-85).
struct HomeCountCard: View {
    let card: HomeModel.Card
    let position: Int
    let action: () -> Void

    var body: some View {
        Group {
            if card.isButton {
                Button(action: action) {
                    content
                }
                .buttonStyle(.fsPlainPress)
                .accessibilityHint(Copy.s02.cardHint)
            } else {
                content
                    .accessibilityElement(children: .combine)
            }
        }
        .fsIdentifier(identifier)
    }

    private var content: some View {
        FSCard(tilt: FSTilt.cardAndRow(position), fill: variant.surface) {
            VStack(alignment: .leading, spacing: FSSpace.Rhythm.two) {
                HStack(spacing: FSSpace.Rhythm.three) {
                    FSMark(mark, tint: variant.text)
                    FSText(card.title, .itemTitle, tint: variant.text)
                    Spacer(minLength: 0)
                    if card.isButton {
                        FSMark(.chevron, tint: variant.text, size: FSSpace.Rhythm.four)
                    }
                }
                FSText(card.countText, .amountDisplay, tint: variant.text)
                    .contentTransition(.numericText())
            }
        }
    }

    private var identifier: FSAccessibilityID {
        switch card.kind {
        case .expiring: FSID.S02.cardExpiring
        case .low: FSID.S02.cardLow
        case .almost: FSID.S02.cardAlmost
        }
    }

    private var mark: FSMarkKind {
        switch card.kind {
        case .expiring: .clock
        case .low: .basket
        case .almost: .jar
        }
    }

    private var variant: FSPalette.Variant {
        switch card.kind {
        case .expiring: .expiring
        case .low: .almostReady
        case .almost: .swap
        }
    }
}

/// M-05: the dot pulses twice when Home appears with an alert that is new
/// since the last visit; never under Reduce Motion.
struct AttentionDot: View {
    @Environment(\.fsReduceMotion) private var reduceMotion
    @State private var enlarged = false

    var body: some View {
        Circle()
            .fill(FSPalette.coralText.color)
            .frame(width: FSMetric.attentionDot, height: FSMetric.attentionDot)
            .scaleEffect(enlarged ? FSMetric.attentionPulse : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(
                    .easeInOut(duration: FSMotionToken.quick.duration)
                        .repeatCount(2, autoreverses: true)
                ) {
                    enlarged = true
                }
            }
    }
}
