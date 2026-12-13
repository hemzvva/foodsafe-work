import FoodSafeCore
import FoodSafeFakes
import Foundation
import Testing
import UserNotifications
@testable import FoodSafeServices

/// A stable failure of the notification fake, so a test can check the detail.
struct FakeNotificationError: Error, CustomNSError, Equatable {
    let code: Int

    init(code: Int = 7) { self.code = code }

    static var errorDomain: String { "FakeNotificationError" }
    var errorCode: Int { code }
    var errorUserInfo: [String: Any] { [:] }
}

/// The notification centre for the digest tests: records every call and
/// answers with settable values.
actor FakeNotificationScheduler: NotificationScheduling {
    enum Call: Sendable, Equatable {
        case authorizationStatus
        case requestAuthorization
        case pendingIdentifiers
        case removePending(identifiers: [String])
        case add(identifier: String, title: String, body: String, dateComponents: DateComponents)
    }

    private(set) var calls: [Call] = []
    var status: UNAuthorizationStatus = .authorized
    var pending: [String] = []
    var requestError: FakeNotificationError?
    var addError: FakeNotificationError?

    func setStatus(_ value: UNAuthorizationStatus) { status = value }
    func setPending(_ value: [String]) { pending = value }
    func setRequestError(_ value: FakeNotificationError?) { requestError = value }
    func setAddError(_ value: FakeNotificationError?) { addError = value }

    func authorizationStatus() async -> UNAuthorizationStatus {
        calls.append(.authorizationStatus)
        return status
    }

    func requestAuthorization() async throws {
        calls.append(.requestAuthorization)
        if let requestError { throw requestError }
    }

    func pendingIdentifiers() async -> [String] {
        calls.append(.pendingIdentifiers)
        return pending
    }

    func removePending(identifiers: [String]) async {
        calls.append(.removePending(identifiers: identifiers))
        pending.removeAll { identifiers.contains($0) }
    }

    func add(identifier: String, title: String, body: String, dateComponents: DateComponents) async throws {
        calls.append(.add(identifier: identifier, title: title, body: body, dateComponents: dateComponents))
        if let addError { throw addError }
        pending.append(identifier)
    }
}

@Suite("UserNotificationsDigest")
struct DigestTests {
    private func makeDigest(
        scheduler: FakeNotificationScheduler,
        sink: FakeEventSink = FakeEventSink()
    ) -> UserNotificationsDigest {
        UserNotificationsDigest(scheduler: scheduler, sink: sink)
    }

    @Test("FIELD-QUALITY §3.3 each notification status maps to its word")
    func authorizationWords() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        let table: [(UNAuthorizationStatus, PermissionState?, String)] = [
            (.authorized, .authorized, "authorized"),
            (.denied, .denied, "denied"),
            (.notDetermined, .notDetermined, "notDetermined"),
            (.provisional, nil, "unknown"),
        ]
        for (status, word, logged) in table {
            await scheduler.setStatus(status)
            #expect(await digest.authorization() == word)
            #expect(await sink.events(of: .digestAuth).last?.detail == logged)
        }
    }

    @Test("B-26 a refused request logs the state it leaves")
    func requestAuthorization() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await scheduler.setStatus(.denied)
        #expect(await digest.requestAuthorization() == .denied)
        #expect(await sink.events(of: .digestAuth).map(\.detail) == ["denied"])
    }

    @Test("FIELD-QUALITY §3.3 an unknown state after the ask stays unknown")
    func requestUnknown() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await scheduler.setStatus(.provisional)
        #expect(await digest.requestAuthorization() == nil)
        #expect(await sink.events(of: .digestAuth).map(\.detail) == ["unknown"])
    }

    @Test("B-26 a failed ask records its error and returns the state")
    func requestFails() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await scheduler.setRequestError(FakeNotificationError())
        await scheduler.setStatus(.notDetermined)
        #expect(await digest.requestAuthorization() == .notDetermined)
        #expect(await sink.events(of: .digestAuth).map(\.detail) == ["FakeNotificationError:7"])
    }

    @Test("B-17 the whole set is replaced: old digest requests removed, new ones added at the minute")
    func replaceAll() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await scheduler.setPending(["digest-2026-04-17", "other"])
        await digest.replace(
            rows: [testRow("Milk", expiry: testDay)],
            today: testDay,
            nowMinute: 600,
            reminderMinute: 1080,
            enabled: true
        )

        let calls = await scheduler.calls
        #expect(calls.count == 3)
        #expect(calls[0] == .pendingIdentifiers)
        // The app owns the notification centre: every pending request goes.
        #expect(calls[1] == .removePending(identifiers: ["digest-2026-04-17", "other"]))
        guard case let .add(identifier, title, body, components) = calls[2] else {
            Issue.record("expected an add, got \(calls[2])")
            return
        }
        #expect(identifier == "digest-2026-04-18")
        #expect(title == "Use these first")
        #expect(body == "Close to its date: Milk.")
        #expect(components.year == 2026 && components.month == 4 && components.day == 18)
        #expect(components.hour == 18 && components.minute == 0)
        #expect(await sink.events(of: .digestSchedule).map(\.detail) == ["n=1"])
    }

    @Test("B-17 one row makes one request per day it is close on")
    func oneRowThreeDays() async throws {
        let scheduler = FakeNotificationScheduler()
        let digest = makeDigest(scheduler: scheduler, sink: FakeEventSink())
        await digest.replace(
            rows: [testRow("Milk", expiry: testDay.adding(days: 2))],
            today: testDay,
            nowMinute: 600,
            reminderMinute: 1080,
            enabled: true
        )
        let identifiers: [String] = await scheduler.calls.compactMap { call in
            if case let .add(identifier, _, _, _) = call { return identifier }
            return nil
        }
        #expect(identifiers == ["digest-2026-04-18", "digest-2026-04-19", "digest-2026-04-20"])
    }

    @Test("B-17 a minute at or after the reminder time drops today")
    func todayPassed() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await digest.replace(
            rows: [testRow("Milk", expiry: testDay)],
            today: testDay,
            nowMinute: 1080,
            reminderMinute: 1080,
            enabled: true
        )
        #expect(await scheduler.calls.filter { call in
            if case .add = call { return true }
            return false
        }.isEmpty)
        #expect(await sink.events(of: .digestSchedule).map(\.detail) == ["n=0"])
    }

    @Test("B-17 the reminder off replaces the set with nothing")
    func replaceEmpty() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await scheduler.setPending(["digest-2026-04-17"])
        await digest.replace(rows: [testRow("Milk", expiry: testDay)], today: testDay,
                             nowMinute: 0, reminderMinute: 1080, enabled: false)
        #expect(await scheduler.calls == [.pendingIdentifiers, .removePending(identifiers: ["digest-2026-04-17"])])
        #expect(await sink.events(of: .digestSchedule).map(\.detail) == ["n=0"])
    }

    @Test("B-26 a failed add logs the error")
    func replaceFails() async throws {
        let scheduler = FakeNotificationScheduler()
        let sink = FakeEventSink()
        let digest = makeDigest(scheduler: scheduler, sink: sink)
        await scheduler.setAddError(FakeNotificationError())
        await digest.replace(
            rows: [testRow("Milk", expiry: testDay)],
            today: testDay,
            nowMinute: 0,
            reminderMinute: 1080,
            enabled: true
        )
        #expect(await sink.events(of: .digestSchedule).map(\.detail) == ["FakeNotificationError:7"])
    }
}
