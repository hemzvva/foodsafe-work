#if DEBUG
import FoodSafeServices

/// The mail seam for tests: a settable answer and a count of asks.
@MainActor
public final class FakeMailService: MailService {
    public var canSend: Bool
    public private(set) var asks = 0

    public init(canSend: Bool = true) {
        self.canSend = canSend
    }

    public func canSendMail() -> Bool {
        asks += 1
        return canSend
    }
}
#endif
