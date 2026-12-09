/// What the report does with the saved diagnostic files (B-25).
public enum AttachmentState: String, Sendable {
    case none
    case included
    case tooLarge = "too-large"
}
