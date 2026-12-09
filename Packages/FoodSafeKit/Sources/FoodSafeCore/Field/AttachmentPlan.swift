/// The outcome of choosing diagnostic files to attach (B-25).
public struct AttachmentPlan: Sendable, Equatable {
    public let state: AttachmentState
    public let files: Int
    public let bytes: Int

    public init(state: AttachmentState, files: Int, bytes: Int) {
        self.state = state
        self.files = files
        self.bytes = bytes
    }
}
