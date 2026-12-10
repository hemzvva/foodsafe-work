import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

/// A stub record that V2 adds, in the test target only (DATA-MODEL §9).
@Model
final class StoredStub {
    var value: Int
    init(value: Int) { self.value = value }
}

/// A stub second schema, in the test target only (DATA-MODEL §9).
enum TestSchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
    static var models: [any PersistentModel.Type] {
        FoodSafeSchemaV1.models + [StoredStub.self as any PersistentModel.Type]
    }
}

/// The stub step from V1 to V2.
enum TestMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [FoodSafeSchemaV1.self, TestSchemaV2.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: FoodSafeSchemaV1.self, toVersion: TestSchemaV2.self)]
    }
}

@MainActor
@Suite("Data: migration")
struct MigrationTests {
    @Test("I-11 to I-18 a V1 file with every record opens with the V2 schema and the plan, and keeps every field")
    func migrates() throws {
        let directory = URL.temporaryDirectory.appending(path: "FoodSafeMigration-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer {
            do { try FileManager.default.removeItem(at: directory) } catch {
                Issue.record("could not remove the temporary store: \(error)")
            }
        }
        let url = directory.appending(path: "store.sqlite")

        do {
            let container = try ModelContainer(
                for: Schema(versionedSchema: FoodSafeSchemaV1.self),
                configurations: ModelConfiguration(url: url)
            )
            let context = container.mainContext
            context.insert(StoredRow(
                id: testUUID(1),
                ingredientId: "tomato",
                name: "Tomato",
                quantityHundredths: 123,
                startingHundredths: 456,
                unitRaw: "g",
                zoneRaw: "fridge",
                expiryDay: 12_345,
                addedAt: 999,
                isEstimate: true,
                notes: "note"
            ))
            context.insert(StoredOutcome(
                id: testUUID(2),
                outcomeRaw: "thrownAway",
                sourceRaw: "cook",
                ingredientId: "egg",
                name: "Egg",
                quantityHundredths: 200,
                unitRaw: "pcs",
                zoneRaw: "fridge",
                daysLeftAtEvent: -3,
                instant: 1000,
                dayNumber: 20_000
            ))
            context.insert(StoredSession(
                recipeId: "tomato-pasta",
                servings: 3,
                currentStep: 2,
                swapsText: "a=b",
                startedAt: 1.25,
                touchedAt: 2.5
            ))
            context.insert(StoredTimer(
                stepPosition: 2,
                startedAt: 1.5,
                duration: 60,
                endsAt: 61.5,
                alarmId: testUUID(3)
            ))
            context.insert(StoredSettings(
                reminderEnabled: true,
                reminderMinute: 321,
                welcomeDone: true,
                starterDone: true,
                revision: 4
            ))
            context.insert(StoredSaved(recipeId: "omelette", savedAt: 77))
            try context.save()
        }

        do {
            let container = try ModelContainer(
                for: Schema(versionedSchema: TestSchemaV2.self),
                migrationPlan: TestMigrationPlan.self,
                configurations: ModelConfiguration(url: url)
            )
            let context = container.mainContext

            let rows = try context.fetch(FetchDescriptor<StoredRow>())
            #expect(rows.count == 1)
            let row = try #require(rows.first)
            #expect(row.id == testUUID(1))
            #expect(row.ingredientId == "tomato")
            #expect(row.name == "Tomato")
            #expect(row.quantityHundredths == 123)
            #expect(row.startingHundredths == 456)
            #expect(row.unitRaw == "g")
            #expect(row.zoneRaw == "fridge")
            #expect(row.expiryDay == 12_345)
            #expect(row.addedAt == 999)
            #expect(row.isEstimate)
            #expect(row.notes == "note")

            let outcomes = try context.fetch(FetchDescriptor<StoredOutcome>())
            #expect(outcomes.count == 1)
            let outcome = try #require(outcomes.first)
            #expect(outcome.id == testUUID(2))
            #expect(outcome.outcomeRaw == "thrownAway")
            #expect(outcome.sourceRaw == "cook")
            #expect(outcome.ingredientId == "egg")
            #expect(outcome.name == "Egg")
            #expect(outcome.quantityHundredths == 200)
            #expect(outcome.unitRaw == "pcs")
            #expect(outcome.zoneRaw == "fridge")
            #expect(outcome.daysLeftAtEvent == -3)
            #expect(outcome.instant == 1000)
            #expect(outcome.dayNumber == 20_000)

            let sessions = try context.fetch(FetchDescriptor<StoredSession>())
            #expect(sessions.count == 1)
            let session = try #require(sessions.first)
            #expect(session.recipeId == "tomato-pasta")
            #expect(session.servings == 3)
            #expect(session.currentStep == 2)
            #expect(session.swapsText == "a=b")
            #expect(session.startedAt == 1.25)
            #expect(session.touchedAt == 2.5)

            let timers = try context.fetch(FetchDescriptor<StoredTimer>())
            #expect(timers.count == 1)
            let timer = try #require(timers.first)
            #expect(timer.stepPosition == 2)
            #expect(timer.startedAt == 1.5)
            #expect(timer.duration == 60)
            #expect(timer.endsAt == 61.5)
            #expect(timer.alarmId == testUUID(3))

            let settings = try context.fetch(FetchDescriptor<StoredSettings>())
            #expect(settings.count == 1)
            let record = try #require(settings.first)
            #expect(record.reminderEnabled)
            #expect(record.reminderMinute == 321)
            #expect(record.welcomeDone)
            #expect(record.starterDone)
            #expect(record.revision == 4)

            let saved = try context.fetch(FetchDescriptor<StoredSaved>())
            #expect(saved.count == 1)
            #expect(saved.first?.recipeId == "omelette")
            #expect(saved.first?.savedAt == 77)
        }
    }
}
