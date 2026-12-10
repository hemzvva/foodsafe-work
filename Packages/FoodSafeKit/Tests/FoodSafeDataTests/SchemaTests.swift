@testable import FoodSafeData
import SwiftData
import Testing

@Suite("Data: the schema")
struct SchemaTests {
    @Test("I-11 to I-18 the schema lists the six records and the plan has no stage")
    func schemaShape() {
        let expected: [any PersistentModel.Type] = [
            StoredRow.self, StoredOutcome.self, StoredSession.self,
            StoredTimer.self, StoredSettings.self, StoredSaved.self,
        ]
        #expect(FoodSafeSchemaV1.models.map { ObjectIdentifier($0) } == expected.map { ObjectIdentifier($0) })
        #expect(FoodSafeSchemaV1.models.count == 6)
        #expect(FoodSafeSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(FoodSafeMigrationPlan.schemas.count == 1)
        #expect(FoodSafeMigrationPlan.stages.isEmpty)
    }
}
