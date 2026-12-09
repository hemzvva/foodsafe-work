import Testing
@testable import FoodSafeCore

/// Every constant equals its row of the policy table, by literal.
@Suite("Policy")
struct PolicyTests {
    @Test("Policy every constant equals its row of the table")
    func constants() {
        #expect(Policy.expiringSoonCardMaxDays == 1)
        #expect(Policy.alertMaxDays == 2)
        #expect(Policy.soonBadgeMaxDays == 3)
        #expect(Policy.kMissing == 1)
        #expect(Policy.queryTrim == [" ", "\t", "\n", "\r"])
        #expect(Policy.digestDays == 14)
        #expect(Policy.defaultReminderMinute == 1080)
        #expect(Policy.timerExtendSeconds == 60)
        #expect(Policy.sessionIdleSeconds == 21600)
        #expect(Policy.alarmSyncToleranceSeconds == 1)
        #expect(Policy.reportAttachmentMaxBytes == 262144)
        #expect(Policy.reportEventLines == 40)
        #expect(Policy.reportNoteMax == 500)
        #expect(Policy.reportFactMax == 60)
        #expect(Policy.logMaxLines == 200)
        #expect(Policy.eventDetailMax == 64)
    }
}
