import Testing
import FoodSafeCore
import FoodSafeFeatures

/// The copy of the surfaces this card builds equals the document's strings
/// (ARCHITECTURE §6: a test compares the strings that the specs write).
@Suite("S-01, S-14 and S-18 copy")
struct CopySurfaceTests {
    @Test("every string of the three surfaces is in SURFACE-SPECS")
    func surfaceCopy() throws {
        let spec = try KitFiles.text("01-PRODUCT/SURFACE-SPECS.md")

        for text in [Copy.s01.wordmark, Copy.s01.getStarted] + Copy.s01.tagline + Copy.s01.promise {
            #expect(spec.contains(text), "\(text)")
        }
        for text in [
            Copy.s14.title, Copy.s14.subtitle, Copy.s14.reminder,
            Copy.s14.addToKitchen, Copy.s14.addOne, Copy.s14.skip,
        ] {
            #expect(spec.contains(text), "\(text)")
        }
        #expect(spec.contains("Each evening at {time}: what to use first."))
        #expect(Copy.s14.reminderLine("6:00 PM") == "Each evening at 6:00 PM: what to use first.")
        #expect(spec.contains("Add {n} items"))
        #expect(Copy.s14.addMany(3) == "Add 3 items")
        #expect(Copy.s14.addMany(1) == Copy.s14.addOne)

        for text in [
            Copy.s18.storeTitle, Copy.s18.storeBody, Copy.s18.recipeTitle,
            Copy.s18.recipeBody, Copy.s18.retry, Copy.s18.report, Copy.s18.still,
        ] {
            #expect(spec.contains(text), "\(text)")
        }
        #expect(spec.contains(Copy.saveFailed))
        #expect(spec.contains(Copy.notificationsOff))
        #expect(spec.contains(Copy.openSettings))
    }

    @Test("the category names are the plural ones of R-00-9")
    func categories() {
        #expect(IngredientCategory.allCases.map(Copy.s14.category) == [
            "Vegetables", "Fruits", "Dairy", "Grains", "Proteins", "Others",
        ])
    }
}
