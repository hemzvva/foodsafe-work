import FoodSafeCore
@testable import FoodSafeData
import Foundation
import SwiftData
import Testing

@MainActor
@Suite("Data: settings")
struct SettingsTests {
    @Test("T-11 a new store holds the defaults")
    func defaults() throws {
        let store = try makeStore()
        let settings = try store.settings()
        #expect(settings.reminderEnabled == false)
        #expect(settings.reminderMinute == Policy.defaultReminderMinute)
        #expect(settings.welcomeDone == false)
        #expect(settings.starterDone == false)
    }

    @Test("T-11 turning the reminder off keeps the minute, and a minute of 1440 is invalid")
    func reminder() throws {
        let store = try makeStore()
        try store.setReminder(enabled: true, minute: 480)
        #expect(try store.settings().reminderEnabled)
        #expect(try store.settings().reminderMinute == 480)
        try store.setReminder(enabled: false, minute: 480)
        #expect(try store.settings().reminderEnabled == false)
        #expect(try store.settings().reminderMinute == 480)
        #expect(throws: WriteError.invalid("minute")) {
            try store.setReminder(enabled: true, minute: 1440)
        }
        #expect(throws: WriteError.invalid("minute")) {
            try store.setReminder(enabled: true, minute: -1)
        }
        #expect(try store.settings().reminderMinute == 480)
    }

    @Test("T-11 every write raises the revision")
    func revision() throws {
        let store = try makeStore()
        let record = try #require(try store.testContext.fetch(FetchDescriptor<StoredSettings>()).first)
        #expect(record.revision == 0)
        try store.setReminder(enabled: true, minute: 60)
        #expect(record.revision == 1)
        try store.setWelcomeDone()
        #expect(record.revision == 2)
        try store.applyStarter([], today: someDay, at: 0)
        #expect(record.revision == 3)
    }
}
