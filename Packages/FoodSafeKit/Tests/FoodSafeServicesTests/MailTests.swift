import FoodSafeCore
import FoodSafeFakes
import Foundation
import Testing
@testable import FoodSafeServices

@Suite("Mail")
struct MailTests {
    @Test("S-19 A-19-5 the composer's raw values map to their words, anything else is failed")
    func composeWords() {
        #expect(MailResult(composeRawValue: 0) == .cancelled)
        #expect(MailResult(composeRawValue: 1) == .saved)
        #expect(MailResult(composeRawValue: 2) == .sent)
        #expect(MailResult(composeRawValue: 3) == .failed)
        #expect(MailResult(composeRawValue: 4) == .failed)
        #expect(MailResult(composeRawValue: -1) == .failed)
    }

    @Test("B-26 the mail words are the documented list")
    func words() {
        #expect(MailResult.allCases.map(\.rawValue) == ["sent", "saved", "cancelled", "failed", "unavailable"])
    }

    @Test("B-26 each composer word is a report.mail line")
    func lines() async throws {
        let folder = try temporaryFolder("mail-lines")
        let log = EventLogStore(folder: folder, clock: { 0 })
        for raw in 0...3 {
            await log.record(.reportMail, MailResult(composeRawValue: raw).rawValue)
        }
        #expect(await log.lines() == [
            "1970-01-01T00:00:00Z report.mail cancelled",
            "1970-01-01T00:00:00Z report.mail saved",
            "1970-01-01T00:00:00Z report.mail sent",
            "1970-01-01T00:00:00Z report.mail failed",
        ])
    }

    @Test("S-19 E-12 the fake says whether mail can be sent")
    @MainActor func fakeMail() {
        let mail = FakeMailService(canSend: false)
        #expect(mail.canSendMail() == false)
        mail.canSend = true
        #expect(mail.canSendMail() == true)
        #expect(mail.asks == 2)
    }
}
