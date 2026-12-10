/// The stored form of a text: every writer cleans a name and a note here, so
/// no record is written raw (DATA-MODEL §2, §5).
enum StoredText {
    /// A name, at most 60 scalars and no control scalar (I-11, I-15).
    static func name(_ text: String) -> String {
        FieldText.clean(text, max: StoreLimits.maxNameScalars)
    }

    /// A note, at most 200 scalars and no control scalar (I-11).
    static func note(_ text: String) -> String {
        FieldText.clean(text, max: StoreLimits.maxNoteScalars)
    }
}
