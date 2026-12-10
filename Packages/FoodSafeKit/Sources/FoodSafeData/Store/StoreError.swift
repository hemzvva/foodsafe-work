/// The failure of a read or of an open (DATA-MODEL §6).
public enum StoreError: Error, Equatable, Sendable {
    /// The store could not be opened or read; the domain and code are those of
    /// the underlying error.
    case cannotOpen(domain: String, code: Int)
}
