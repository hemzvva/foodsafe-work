import Foundation

#if canImport(MessageUI)
import MessageUI
#endif

/// The result of the mail composer, as S-19 shows it and the event log writes
/// it (FIELD-QUALITY §3.1, B-26).
public enum MailResult: String, Sendable, CaseIterable, Equatable {
    case sent
    case saved
    case cancelled
    case failed
    case unavailable

    /// The word of an `MFMailComposeResult` raw value: cancelled is 0, saved 1,
    /// sent 2 and failed 3; any other value is `failed` (S-19 A-19-5).
    public init(composeRawValue: Int) {
        switch composeRawValue {
        case 0: self = .cancelled
        case 1: self = .saved
        case 2: self = .sent
        case 3: self = .failed
        default: self = .failed
        }
    }
}

/// The mail seam (ARCHITECTURE §4): whether the phone can send mail. The App
/// target presents the composer and reports its result.
public protocol MailService: Sendable {
    /// Whether a mail account is set up; false is the E-12 branch of S-19.
    @MainActor func canSendMail() -> Bool
}

/// The real check, on the phone's Mail app.
public struct SystemMailService: MailService {
    public init() {}

    @MainActor public func canSendMail() -> Bool {
        #if canImport(MessageUI)
        MFMailComposeViewController.canSendMail()
        #else
        false
        #endif
    }
}
