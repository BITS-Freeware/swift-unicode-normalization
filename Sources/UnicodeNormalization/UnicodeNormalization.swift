// UnicodeNormalization — M0 skeleton.
// The public API surface; the real implementation lands in M1/M2.

public enum NormalizationForm: Sendable {
    case nfc
    case nfd
    case nfkc
    case nfkd
}

public enum UnicodeNormalization {
    // TODO(M1/M2): real decomposition/composition. Not yet implemented.
    public static func normalize(_ string: String, to form: NormalizationForm) -> String {
        return string
    }
}
