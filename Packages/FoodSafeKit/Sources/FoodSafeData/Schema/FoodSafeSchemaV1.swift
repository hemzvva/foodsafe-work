import SwiftData

/// The first stored schema: six records with no relationship (DATA-MODEL §3).
///
/// A field follows the encoding of DATA-MODEL §2: a quantity is hundredths, a
/// day is `CalendarDay.dayNumber`, an enum is its raw value, and an instant of
/// stock is epoch seconds as `Int`.
public enum FoodSafeSchemaV1: VersionedSchema {
    /// 1.0.0. Computed because `Schema.Version` is not `Sendable` and a stored
    /// static would be shared mutable state under Swift 6 (DATA-MODEL §11).
    public static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    /// The six records, in the order of DATA-MODEL §3.
    public static var models: [any PersistentModel.Type] {
        [
            StoredRow.self, StoredOutcome.self, StoredSession.self,
            StoredTimer.self, StoredSettings.self, StoredSaved.self,
        ]
    }

    /// One stock row and its note (I-11 to I-14).
    @Model
    public final class StoredRow {
        public var id: String
        public var ingredientId: String?
        public var name: String
        public var quantityHundredths: Int
        public var startingHundredths: Int
        public var unitRaw: String
        public var zoneRaw: String
        public var expiryDay: Int
        public var addedAt: Int
        public var isEstimate: Bool
        public var notes: String

        public init(
            id: String,
            ingredientId: String?,
            name: String,
            quantityHundredths: Int,
            startingHundredths: Int,
            unitRaw: String,
            zoneRaw: String,
            expiryDay: Int,
            addedAt: Int,
            isEstimate: Bool,
            notes: String
        ) {
            self.id = id
            self.ingredientId = ingredientId
            self.name = name
            self.quantityHundredths = quantityHundredths
            self.startingHundredths = startingHundredths
            self.unitRaw = unitRaw
            self.zoneRaw = zoneRaw
            self.expiryDay = expiryDay
            self.addedAt = addedAt
            self.isEstimate = isEstimate
            self.notes = notes
        }
    }

    /// One finished or thrown-away row (I-15, B-18).
    @Model
    public final class StoredOutcome {
        public var id: String
        public var outcomeRaw: String
        public var sourceRaw: String
        public var ingredientId: String?
        public var name: String
        public var quantityHundredths: Int
        public var unitRaw: String
        public var zoneRaw: String
        public var daysLeftAtEvent: Int
        public var instant: Int
        public var dayNumber: Int

        public init(
            id: String,
            outcomeRaw: String,
            sourceRaw: String,
            ingredientId: String?,
            name: String,
            quantityHundredths: Int,
            unitRaw: String,
            zoneRaw: String,
            daysLeftAtEvent: Int,
            instant: Int,
            dayNumber: Int
        ) {
            self.id = id
            self.outcomeRaw = outcomeRaw
            self.sourceRaw = sourceRaw
            self.ingredientId = ingredientId
            self.name = name
            self.quantityHundredths = quantityHundredths
            self.unitRaw = unitRaw
            self.zoneRaw = zoneRaw
            self.daysLeftAtEvent = daysLeftAtEvent
            self.instant = instant
            self.dayNumber = dayNumber
        }
    }

    /// The cooking in progress (I-16, B-22).
    @Model
    public final class StoredSession {
        public var recipeId: String
        public var servings: Int
        public var currentStep: Int
        public var swapsText: String
        public var startedAt: Double
        public var touchedAt: Double

        public init(
            recipeId: String,
            servings: Int,
            currentStep: Int,
            swapsText: String,
            startedAt: Double,
            touchedAt: Double
        ) {
            self.recipeId = recipeId
            self.servings = servings
            self.currentStep = currentStep
            self.swapsText = swapsText
            self.startedAt = startedAt
            self.touchedAt = touchedAt
        }
    }

    /// One step timer of that session (I-17).
    @Model
    public final class StoredTimer {
        public var stepPosition: Int
        public var startedAt: Double
        public var duration: Double
        public var endsAt: Double
        public var alarmId: String?

        public init(
            stepPosition: Int,
            startedAt: Double,
            duration: Double,
            endsAt: Double,
            alarmId: String?
        ) {
            self.stepPosition = stepPosition
            self.startedAt = startedAt
            self.duration = duration
            self.endsAt = endsAt
            self.alarmId = alarmId
        }
    }

    /// The daily reminder and the two first-run flags (I-18).
    @Model
    public final class StoredSettings {
        public var reminderEnabled: Bool
        public var reminderMinute: Int
        public var welcomeDone: Bool
        public var starterDone: Bool
        public var revision: Int

        public init(
            reminderEnabled: Bool,
            reminderMinute: Int,
            welcomeDone: Bool,
            starterDone: Bool,
            revision: Int
        ) {
            self.reminderEnabled = reminderEnabled
            self.reminderMinute = reminderMinute
            self.welcomeDone = welcomeDone
            self.starterDone = starterDone
            self.revision = revision
        }
    }

    /// One recipe saved with the heart (I-18).
    @Model
    public final class StoredSaved {
        public var recipeId: String
        public var savedAt: Int

        public init(recipeId: String, savedAt: Int) {
            self.recipeId = recipeId
            self.savedAt = savedAt
        }
    }
}
