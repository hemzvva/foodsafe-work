import SwiftUI

/// The cook-next card of S-02 (R-02-4, D-X-88): the dish, the label, the
/// title, the time and servings (R-00-15) and B-21's second line.
struct HomeCookNextCard: View {
    let card: HomeModel.CookNext
    let position: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            FSCard(tilt: FSTilt.cardAndRow(position)) {
                HStack(alignment: .top, spacing: FSSpace.Rhythm.three) {
                    ArtImageView(.dish(recipeId: card.recipeId, mainCategory: card.mainCategory))
                        .frame(width: FSMetric.inventoryRowArt, height: FSMetric.inventoryRowArt)
                    VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                        FSText(Copy.s02.cookNext, .metadata, tint: FSPalette.greenDeep)
                        FSText(card.title, .itemTitle)
                        FSText(card.metaText, .metadata, tint: FSPalette.inkSoft)
                        FSText(card.line, .metadata, tint: FSPalette.inkSoft)
                    }
                    Spacer(minLength: 0)
                    FSMark(.chevron, size: FSSpace.Rhythm.four)
                }
            }
        }
        .buttonStyle(.fsPlainPress)
        .fsIdentifier(FSID.S02.cookNext)
    }
}

/// The card of the cooking session (R-02-5, D-02-5): the label, the recipe,
/// the step and the label of the timer that ends first, refreshed every second
/// by the model while the card is on screen.
struct HomeCookingNowCard: View {
    let card: HomeModel.CookingNow
    let position: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            FSCard(tilt: FSTilt.cardAndRow(position)) {
                VStack(alignment: .leading, spacing: FSSpace.Rhythm.one) {
                    FSText(Copy.s02.cookingNow, .metadata, tint: FSPalette.greenDeep)
                    FSText(card.title, .itemTitle)
                    FSText(card.stepText, .body)
                    if let timerText = card.timerText {
                        FSText(timerText, .timerDigitsSmall, tint: FSPalette.greenDeep)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.fsPlainPress)
        .fsIdentifier(FSID.S02.cookingNow)
    }
}
