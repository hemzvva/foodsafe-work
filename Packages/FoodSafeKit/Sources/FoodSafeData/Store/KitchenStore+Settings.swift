import FoodSafeCore
import Foundation
import SwiftData


/// The settings and saved-recipe operations of DATA-MODEL §6.
extension KitchenStore {
    /// The one settings record.
    public func settings() throws -> SettingsRecord {
        let stored = try currentSettings()
        return SettingsRecord(
            reminderEnabled: stored.reminderEnabled,
            reminderMinute: stored.reminderMinute,
            welcomeDone: stored.welcomeDone,
            starterDone: stored.starterDone
        )
    }

    /// Stores both values (the minute must be 0 to 1439) and raises the
    /// revision.
    public func setReminder(enabled: Bool, minute: Int) throws {
        guard (0...1439).contains(minute) else { throw WriteError.invalid("minute") }
        let stored = try currentSettings()
        stored.reminderEnabled = enabled
        stored.reminderMinute = minute
        stored.revision += 1
        try commitChanges("settings")
    }

    /// Sets the flag that S-01 was passed.
    public func setWelcomeDone() throws {
        let stored = try currentSettings()
        stored.welcomeDone = true
        stored.revision += 1
        try commitChanges("settings")
    }

    /// The ids of the saved recipes.
    public func saved() throws -> Set<String> {
        Set(try fetch(FetchDescriptor<StoredSaved>()).map(\.recipeId))
    }

    /// Adds or removes the record of one saved recipe.
    public func setSaved(_ recipeId: String, _ isSaved: Bool, at: Int) throws {
        guard StoredChecks.isContentId(recipeId) else { throw WriteError.invalid("recipe") }
        let descriptor = FetchDescriptor<StoredSaved>(predicate: #Predicate { $0.recipeId == recipeId })
        let records = try fetch(descriptor)
        if isSaved {
            if records.isEmpty { context.insert(StoredSaved(recipeId: recipeId, savedAt: at)) }
        } else {
            for record in records { context.delete(record) }
        }
        try commitChanges("saved")
    }

    /// The one settings record, made with its defaults when the store has none.
    func currentSettings() throws -> StoredSettings {
        let all = try fetch(FetchDescriptor<StoredSettings>())
        if let kept = all.max(by: { $0.revision < $1.revision }) { return kept }
        let fresh = StoredSettings(
            reminderEnabled: false,
            reminderMinute: Policy.defaultReminderMinute,
            welcomeDone: false,
            starterDone: false,
            revision: 0
        )
        context.insert(fresh)
        return fresh
    }
}
