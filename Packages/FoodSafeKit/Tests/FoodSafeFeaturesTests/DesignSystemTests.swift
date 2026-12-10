import Foundation
import Testing
import FoodSafeFeatures

@Suite("DESIGN-SYSTEM tables")
struct DesignSystemTests {
    private func document() throws -> String {
        try KitFiles.text("02-DESIGN/DESIGN-SYSTEM.md")
    }

    private func numbers(_ text: String?) -> [Double] {
        guard let text else { return [] }
        return KitMarkdown.signedDecimals(in: text)
    }

    private func sizes(_ text: String?) -> [Double] {
        guard let text else { return [] }
        return KitMarkdown.allNumbers(in: text)
    }

    private func table(_ section: String) throws -> KitTable {
        let tables = KitMarkdown.tables(in: try document(), under: section)
        return try #require(tables.first)
    }

    @Test("DESIGN-SYSTEM §1 the space tokens equal the table")
    func space() throws {
        let table = try table("## 1.")
        #expect(sizes(table.row("inset")?.element(1)).first == Double(FSSpace.inset))
        #expect(sizes(table.row("insetWelcome")?.element(1)).first == Double(FSSpace.insetWelcome))
        let rhythm = sizes(table.row("rhythm.1")?.element(1))
        #expect(rhythm == [
            Double(FSSpace.Rhythm.one), Double(FSSpace.Rhythm.two), Double(FSSpace.Rhythm.three),
            Double(FSSpace.Rhythm.four), Double(FSSpace.Rhythm.five), Double(FSSpace.Rhythm.six),
            Double(FSSpace.Rhythm.seven),
        ])
        #expect(sizes(table.row("gap.stack")?.element(1)).first == Double(FSSpace.stack))
        #expect(sizes(table.row("gap.tight")?.element(1)).first == Double(FSSpace.tight))
        #expect(sizes(table.row("gap.tile")?.element(1)).first == Double(FSSpace.tile))
        #expect(sizes(table.row("section")?.element(1)).first == Double(FSSpace.section))
    }

    @Test("DESIGN-SYSTEM §2 the radii and strokes equal the table")
    func shape() throws {
        let table = try table("## 2.")
        #expect(sizes(table.row("radius.card")?.element(1)).first == Double(FSRadius.card))
        #expect(sizes(table.row("radius.row")?.element(1)).first == Double(FSRadius.row))
        #expect(sizes(table.row("radius.tile")?.element(1)).first == Double(FSRadius.tile))
        #expect(sizes(table.row("radius.input")?.element(1)).first == Double(FSRadius.input))
        #expect(sizes(table.row("radius.search")?.element(1)).first == Double(FSRadius.search))
        #expect(sizes(table.row("radius.hero")?.element(1)).first == Double(FSRadius.hero))
        #expect(sizes(table.row("stroke.hair")?.element(1)).first == Double(FSStroke.hair))
        #expect(sizes(table.row("stroke.card")?.element(1)).first == Double(FSStroke.card))
    }

    @Test("DESIGN-SYSTEM §3 the component minimums equal the table")
    func components() throws {
        let table = try table("## 3.")
        let expected: [String: [CGFloat]] = [
            "Primary button": [FSMetric.primaryButtonMinHeight],
            "Secondary button": [FSMetric.secondaryButtonMinHeight],
            "Field": [FSMetric.fieldMinHeight],
            "Search field": [FSMetric.searchFieldMinHeight],
            "Chip": [FSMetric.chipDrawnHeight, FSMetric.chipTapSize],
            "Status pill": [FSMetric.statusPillMinHeight],
            "Category tile": [FSMetric.categoryTileMinHeight],
            "Inventory row": [FSMetric.inventoryRowMinHeight],
            "Recipe card": [FSMetric.recipeCardMinHeight],
            "Meal card": [FSMetric.mealCardMinHeight],
            "Swap row": [FSMetric.swapRowMinHeight],
            "Priority row": [FSMetric.priorityRowMinHeight],
            "Settings row": [FSMetric.settingsRowMinHeight],
            "Alert banner": [FSMetric.alertBannerMinHeight],
            "Icon button": [FSMetric.iconButtonDrawn, FSMetric.iconButtonTap],
            "Checkbox": [FSMetric.checkboxDrawn, FSMetric.checkboxTap],
            "Step number": [FSMetric.stepNumber],
            "Progress trough": [FSMetric.progressTroughWidth, FSMetric.progressTroughHeight],
            "Add button (floating)": [FSMetric.addButton],
        ]
        for (name, values) in expected {
            let row = try #require(table.row(name), "\(name)")
            #expect(sizes(row.element(2)).map { CGFloat($0) } == values, "\(name)")
        }
    }

    @Test("DESIGN-SYSTEM §4 the tilts equal the table and stay under their caps")
    func tilt() throws {
        let table = try table("## 4.")
        let titleRow = try #require(table.row("Screen title"))
        #expect(numbers(titleRow.element(1)) == FSTilt.screenTitlePool)
        #expect(numbers(table.row("Section heading")?.element(1)) == FSTilt.sectionHeading)
        #expect(numbers(table.row("Primary button")?.element(1)).first == FSTilt.primaryButton)
        #expect(numbers(table.row("Secondary button")?.element(1)).first == FSTilt.secondaryButton)
        #expect(numbers(table.row("Chip")?.element(1)) == FSTilt.chip)
        #expect(numbers(table.row("Category tile")?.element(1)) == FSTilt.categoryTile)
        #expect(numbers(table.row("Field")?.element(1)) == [-FSTilt.fieldMax, FSTilt.fieldMax])
        #expect(numbers(table.row("Picture thumbnail")?.element(1)) == FSTilt.thumbnail)
        let welcome = numbers(table.row("Welcome wordmark")?.element(1))
        #expect(welcome.first == FSTilt.welcomeWordmark)
        #expect(welcome.dropFirst().first == FSTilt.welcomeTagline)

        let cardRow = try #require(table.row("Card and row"))
        let cap = try #require(numbers(cardRow.element(2)).first)
        #expect(numbers(cardRow.element(1)) == [-0.45, 0.55])
        #expect(FSTilt.cardAndRow.allSatisfy { abs($0) <= cap })

        let all: [Double] = FSTilt.screenTitlePool + FSTilt.sectionHeading + FSTilt.chip
            + FSTilt.categoryTile + FSTilt.cardAndRow + FSTilt.thumbnail
            + [FSTilt.primaryButton, FSTilt.secondaryButton, FSTilt.fieldMax,
               FSTilt.welcomeWordmark, FSTilt.welcomeTagline]
        #expect(all.allSatisfy { abs($0) <= FSTilt.cap })
    }

    @Test("DESIGN-SYSTEM §4 the card tilt stops after the tenth row and tilt is off at accessibility sizes")
    func tiltRules() {
        #expect(FSTilt.cardAndRow(0) == -0.45)
        #expect(FSTilt.cardAndRow(1) == 0.45)
        #expect(FSTilt.cardAndRow(10) == 0)
        #expect(FSTilt.cardAndRow(11) == 0)
        #expect(FSTilt.isEnabled(.large))
        #expect(!FSTilt.isEnabled(.accessibility1))
        #expect(FSMetric.minimumTap == 44)
    }
}
