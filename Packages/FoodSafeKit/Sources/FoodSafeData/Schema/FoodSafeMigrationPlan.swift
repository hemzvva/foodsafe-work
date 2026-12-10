import SwiftData

/// The migration plan of the first release: one schema and no stage
/// (DATA-MODEL §3, §9).
///
/// A later release adds `FoodSafeSchemaV2` beside V1 and one stage from V1 to
/// V2; V1's classes stay in the code for the migration test.
public enum FoodSafeMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] { [FoodSafeSchemaV1.self] }
    public static var stages: [MigrationStage] { [] }
}
