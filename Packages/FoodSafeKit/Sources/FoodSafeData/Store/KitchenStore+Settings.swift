import FoodSafeCore
import Foundation
import SwiftData


/// The settings and saved-recipe operations of DATA-MODEL §6.
extension KitchenStore {
    /// The settings of a new install (DATA-MODEL §3), built once.
    static var defaultSettings: SettingsRecord {
        SettingsRecord(
            reminderEnabled: false,
            reminderMinute: Policy.defaultReminderMinute,
            welcomeDone: false,
            starterDone: false
        )
    }

    /// The stored record of a new install.
    static func freshSettings() -> StoredSettings {
        let defaults = defaultSettings
        return StoredSettings(
            reminderEnabled: defaults.reminderEnabled,
            reminderMinute: defaults.reminderMinute,
            welcomeDone: defaults.welcomeDone,
            starterDone: defaults.starterDone,
            revision: 0
        )
    }

    /// The one settings record. A read never writes: a store with none (which
    /// `open` never leaves) reads as the defaults.
    public func settings() throws -> SettingsRecord {
        let all = try fetch(FetchDescriptor<StoredSettings>())
        guard let stored = all.max(by: { $0.revision < $1.revision }) else {
            return KitchenStore.defaultSettings
        }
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
        guard (0...1439).contains(minute) else { throw invalid("minute", check: .settings) }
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
        guard StoredChecks.isContentId(recipeId) else { throw invalid("recipe", check: .saved) }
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
        let fresh = KitchenStore.freshSettings()
        context.insert(fresh)
        return fresh
    }
}
