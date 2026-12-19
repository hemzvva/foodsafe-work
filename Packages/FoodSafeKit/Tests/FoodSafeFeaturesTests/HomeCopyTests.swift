import Testing
import FoodSafeCore
import FoodSafeFeatures

@Suite("S-02, S-12 and S-17 copy")
struct HomeCopyTests {
    @Test("every string of the three surfaces is in SURFACE-SPECS")
    func surfaceCopy() throws {
        let spec = try KitFiles.text("01-PRODUCT/SURFACE-SPECS.md")
        for text in [
            Copy.s02.title, Copy.s02.savedLabel, Copy.s02.settingsLabel, Copy.s02.addLabel,
            Copy.s02.overview, Copy.s02.cardExpiring, Copy.s02.cardLow, Copy.s02.cardAlmost,
            Copy.s02.calm, Copy.s02.cookNext, Copy.s02.cookingNow,
            Copy.s02.emptyTitle, Copy.s02.emptyMessage, Copy.s02.emptyAction,
            Copy.s12.title, Copy.s12.tipsTitle, Copy.s12.tipsCopy, Copy.s12.findRecipes,
            Copy.s12.allClearTitle, Copy.s12.allClearMessage,
            Copy.s17.title, Copy.s17.usedLabel, Copy.s17.thrownLabel, Copy.s17.note,
        ] {
            #expect(spec.contains(text), "\(text)")
        }
        #expect(spec.contains("Mark {name} as used up"))
        #expect(Copy.s12.checkLabel("Spinach") == "Mark Spinach as used up")
        #expect(spec.contains("Used up: {name}"))
        #expect(Copy.undoUsedUp("Spinach") == "Used up: Spinach")
    }

    @Test("R-00-1 counts and R-00-15 metadata")
    func sharedTexts() {
        #expect(Copy.itemCount(0) == "0 items")
        #expect(Copy.itemCount(1) == "1 item")
        #expect(Copy.itemCount(2) == "2 items")
        #expect(Copy.attentionCount(1) == "1 item needs attention")
        #expect(Copy.attentionCount(3) == "3 items need attention")
        #expect(Copy.alertNames(["A", "B", "C"], more: 1) == "A, B, C and 1 more")
        #expect(Copy.alertNames(["A", "B"], more: 0) == "A, B")
        #expect(Copy.recipeMeta(minutes: 15, servings: 3) == "15 min · 3 servings")
        #expect(Copy.recipeMeta(minutes: 5, servings: 1) == "5 min · 1 serving")
        #expect(Copy.stepOf(2, 7) == "Step 2 of 7")
    }
}
