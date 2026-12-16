import Testing
import FoodSafeCore
import FoodSafeFeatures

@Suite("S-18 Data problem, A-18")
@MainActor
struct DataProblemModelTests {
    @Test("A-18-1 the store variant has exactly the two controls")
    func storeVariant() async {
        let model = DataProblemModel(variant: .store, retry: { true })
        #expect(model.variant == .store)
        #expect(model.title == Copy.s18.storeTitle)
        #expect(model.body == Copy.s18.storeBody)
        #expect(model.actions == [.retry, .report])
        #expect(model.art != DataProblemModel(variant: .recipe, retry: { true }).art)
    }

    @Test("A-18-2 the recipe variant is the content's")
    func recipeVariant() {
        let model = DataProblemModel(variant: .recipe, retry: { true })
        #expect(model.title == Copy.s18.recipeTitle)
        #expect(model.body == Copy.s18.recipeBody)
    }

    @Test("A-18-3 a retry that works leaves; one that fails shows Still")
    func retry() async {
        let failing = DataProblemModel(variant: .store, retry: { false })
        await failing.tryAgain()
        #expect(!failing.isRetrying)
        #expect(failing.retryFailed)

        let working = DataProblemModel(variant: .store, retry: { true })
        await working.tryAgain()
        #expect(!working.retryFailed)
    }

    @Test("A-18-4 the report reads Items: unknown and Reminder: unknown")
    func report() throws {
        let lines = ["2026-04-18T09:21:07Z store.open.fail test:7"]
        let model = DataProblemModel(variant: .store, eventLines: lines, retry: { false })

        model.reportProblem()

        let seed = try #require(model.reportSeed)
        #expect(seed.items == nil)
        #expect(seed.reminderMinute == -1)
        #expect(seed.eventLines == lines)
        let text = ProblemReport.build(seed)
        #expect(text.contains("Items: unknown"))
        #expect(text.contains("Reminder: unknown"))
        #expect(text.contains("store.open.fail"))
    }
}
