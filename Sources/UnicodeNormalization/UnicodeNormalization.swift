// UnicodeNormalization — NFD/NFKD/NFC/NFKC per UAX #15.

public enum NormalizationForm: Sendable {
    case nfc
    case nfd
    case nfkc
    case nfkd
}

public enum UnicodeNormalization {

    // Test seam: counts how many times isNormalized returned via the
    // quick-check fast path (no full normalization performed).
    static var fastPathReturns: Int = 0

    static func ccc(of cp: UInt32) -> UInt8 {
        for entry in UnicodeNormalizationData.canonicalCombiningClassRanges
        where entry.start <= cp && cp <= entry.end {
            return entry.value
        }
        return 0
    }

    static func hangulL(_ cp: UInt32) -> Bool { 0x1100 <= cp && cp <= 0x115F }
    static func hangulV(_ cp: UInt32) -> Bool { 0x1161 <= cp && cp <= 0x11A7 }
    static func hangulT(_ cp: UInt32) -> Bool { 0x11A8 <= cp && cp <= 0x11FF }
    static func isHangulSyllable(_ cp: UInt32) -> Bool { 0xAC00 <= cp && cp <= 0xD7A3 }

    static func hangulDecomposition(_ cp: UInt32) -> [UInt32]? {
        guard isHangulSyllable(cp) else { return nil }
        let s = cp - 0xAC00
        let l = 0x1100 + s / 588
        let v = 0x1161 + (s % 588) / 28
        return s % 28 == 0 ? [l, v] : [l, v, 0x11A8 + (s % 28 - 1)]
    }

    static func decomposeScalar(_ cp: UInt32, compat: Bool) -> [UInt32] {
        if let hangul = hangulDecomposition(cp) { return hangul }
        if compat, let map = UnicodeNormalizationData.compatibilityDecomposition[cp] {
            return map.flatMap { decomposeScalar($0, compat: compat) }
        }
        if let map = UnicodeNormalizationData.canonicalDecomposition[cp] {
            return map.flatMap { decomposeScalar($0, compat: compat) }
        }
        return [cp]
    }

    static func decompose(_ scalar: Unicode.Scalar, compat: Bool) -> [UInt32] {
        decomposeScalar(UInt32(scalar.value), compat: compat)
    }

    static func orderedByCCC(_ codepoints: [UInt32]) -> [UInt32] {
        var out: [UInt32] = []
        out.reserveCapacity(codepoints.count)
        var i = 0
        while i < codepoints.count {
            let cp = codepoints[i]
            if ccc(of: cp) == 0 {
                out.append(cp)
                i += 1
                var runStart = i
                while i < codepoints.count && ccc(of: codepoints[i]) > 0 { i += 1 }
                let run = Array(codepoints[runStart..<i])
                let sorted = run.enumerated().sorted { a, b in
                    let ca = ccc(of: a.element)
                    let cb = ccc(of: b.element)
                    return ca == cb ? a.offset < b.offset : ca < cb
                }
                out.append(contentsOf: sorted.map { $0.element })
            } else {
                // leading run of marks with no starter: sort the whole leading run
                var runStart = i
                while i < codepoints.count && ccc(of: codepoints[i]) > 0 { i += 1 }
                let run = Array(codepoints[runStart..<i])
                let sorted = run.enumerated().sorted { a, b in
                    let ca = ccc(of: a.element)
                    let cb = ccc(of: b.element)
                    return ca == cb ? a.offset < b.offset : ca < cb
                }
                out.append(contentsOf: sorted.map { $0.element })
            }
        }
        return out
    }

    static func compose(_ codepoints: [UInt32], compat: Bool) -> String.UnicodeScalarView {
        var out: [UInt32] = []
        out.reserveCapacity(codepoints.count)
        var i = 0
        while i < codepoints.count {
            let first = codepoints[i]
            if hangulL(first) {
                var v: UInt32?
                var t: UInt32?
                var k = i + 1
                while k < codepoints.count {
                    if v == nil && hangulV(codepoints[k]) { v = codepoints[k]; k += 1; continue }
                    if t == nil && hangulT(codepoints[k]) { t = codepoints[k]; k += 1; continue }
                    break
                }
                if let v = v {
                    let s = (first - 0x1100) * 588 + (v - 0x1161) * 28
                    if let t = t {
                        out.append(0xAC00 + s + (t - 0x11A8 + 1))
                    } else {
                        out.append(0xAC00 + s)
                    }
                    i = k
                    continue
                }
                out.append(first)
                i += 1
                continue
            }
            var current = first
            var pending: [UInt32] = []
            var pendingMaxCCC: UInt8 = 0
            var j = i + 1
            var done = false
            while j < codepoints.count {
                let cp = codepoints[j]
                let cc = ccc(of: cp)
                // Try composition (only when the mark is higher than pending max).
                if (cc > pendingMaxCCC || pending.isEmpty),
                   let composed = UnicodeNormalizationData.compositionTable[(UInt64(current) << 32) | UInt64(cp)],
                   !UnicodeNormalizationData.compositionExclusions.contains(composed) {
                    current = composed
                    j += 1
                    continue
                }
                if cc == 0 {
                    // New starter: flush current + pending, restart with cp.
                    out.append(current)
                    out.append(contentsOf: pending)
                    i = j
                    done = true
                    break
                }
                pending.append(cp)
                if cc > pendingMaxCCC { pendingMaxCCC = cc }
                j += 1
            }
            if !done {
                out.append(current)
                out.append(contentsOf: pending)
                i = codepoints.count
            }
        }
        var outView = String.UnicodeScalarView()
        for cp in out { if let s = Unicode.Scalar(cp) { outView.append(s) } }
        return outView
    }

    // MARK: - Case folding

    public enum CaseFoldingMode: Sendable {
        case simple
        case full
        case turkicSimple
        case turkicFull
    }

    public static func simpleCaseFold(_ string: String) -> String {
        fold(string, table: UnicodeNormalizationData.simpleCaseFolding)
    }

    public static func fullCaseFold(_ string: String) -> String {
        fold(string, table: UnicodeNormalizationData.fullCaseFolding)
    }

    public static func turkicSimpleCaseFold(_ string: String) -> String {
        fold(string, table: turkicTable(simple: true))
    }

    public static func turkicFullCaseFold(_ string: String) -> String {
        fold(string, table: turkicTable(simple: false))
    }

    /// NFKC_Casefold per DerivedNormalizationProps.txt: NFKC + full case fold +
    /// removal of Default_Ignorable_Code_Points, repeated until stable, with NFC
    /// after mapping each character.
    public static func nfkcCasefold(_ string: String) -> String {
        var text = normalize(string, to: .nfkc)
        while true {
            var out = String.UnicodeScalarView()
            for scalar in text.unicodeScalars {
                let cp = UInt32(scalar.value)
                if let mapping = UnicodeNormalizationData.nfkcCasefold[cp] {
                    for h in mapping { if let s = Unicode.Scalar(h) { out.append(s) } }
                } else {
                    out.append(scalar)
                }
            }
            var next = String(out)
            next = normalize(next, to: .nfc)
            if scalarsEqual(next, text) { return next }
            text = next
        }
    }

    private static func scalarsEqual(_ a: String, _ b: String) -> Bool {
        let av = a.unicodeScalars, bv = b.unicodeScalars
        guard av.count == bv.count else { return false }
        return zip(av, bv).allSatisfy { $0.value == $1.value }
    }

    private static func turkicTable(simple: Bool) -> [UInt32: [UInt32]] {
        var table = simple ? UnicodeNormalizationData.simpleCaseFolding : UnicodeNormalizationData.fullCaseFolding
        for (cp, mapping) in UnicodeNormalizationData.turkicCaseFolding {
            table[cp] = mapping
        }
        return table
    }

    private static func fold(_ string: String, table: [UInt32: [UInt32]]) -> String {
        var out = String.UnicodeScalarView()
        for scalar in string.unicodeScalars {
            let cp = UInt32(scalar.value)
            if let mapping = table[cp] {
                for h in mapping { if let s = Unicode.Scalar(h) { out.append(s) } }
            } else {
                out.append(scalar)
            }
        }
        return String(out)
    }

    // MARK: - Caseless matching (UAX #44, D145 to D147)

    /// Caseless matching compares two strings after applying the matching
    /// transform to each. The four transforms are:
    /// - default: full case fold (D145).
    /// - canonical: NFC, then full case fold (D146).
    /// - compatibility: NFKC, then full case fold (D147).
    /// - identifier: NFKC_Casefold (the precomputed mapping from
    ///   DerivedNormalizationProps.txt), used for identifier matching.
    public enum CaselessMatching: Sendable {
        case `default`
        case canonical
        case compatibility
        case identifier
    }

    /// Default caseless matching (D145): compare after full case folding.
    public static func defaultCaselessMatch(_ a: String, _ b: String) -> Bool {
        scalarsEqual(fullCaseFold(a), fullCaseFold(b))
    }

    /// Canonical caseless matching (D146): compare after NFC and full case
    /// folding. This is the default for most comparisons; it differs from
    /// default caseless matching when the two strings are canonically equal
    /// but in different normalization forms.
    public static func canonicalCaselessMatch(_ a: String, _ b: String) -> Bool {
        let fa = fullCaseFold(normalize(a, to: .nfc))
        let fb = fullCaseFold(normalize(b, to: .nfc))
        return scalarsEqual(fa, fb)
    }

    /// Compatibility caseless matching (D147): compare after NFKC and full
    /// case folding. This also matches strings that differ only by
    /// compatibility decompositions (for example "ß" and "ss").
    public static func compatibilityCaselessMatch(_ a: String, _ b: String) -> Bool {
        let fa = fullCaseFold(normalize(a, to: .nfkc))
        let fb = fullCaseFold(normalize(b, to: .nfkc))
        return scalarsEqual(fa, fb)
    }

    /// Identifier caseless matching: compare after NFKC_Casefold.
    public static func identifierCaselessMatch(_ a: String, _ b: String) -> Bool {
        scalarsEqual(nfkcCasefold(a), nfkcCasefold(b))
    }

    /// Caseless matching for the given mode.
    public static func caselessMatch(_ a: String, _ b: String, _ mode: CaselessMatching) -> Bool {
        switch mode {
        case .default: return defaultCaselessMatch(a, b)
        case .canonical: return canonicalCaselessMatch(a, b)
        case .compatibility: return compatibilityCaselessMatch(a, b)
        case .identifier: return identifierCaselessMatch(a, b)
        }
    }

    public static func normalize(_ string: String, to form: NormalizationForm) -> String {
        // No fast path: the quick check is only valid for isNormalized.
        // A string can have all-YES scalars and still need canonical
        // reordering or composition, so normalize must always do the full work.
        switch form {
        case .nfd, .nfkd:
            let compat = (form == .nfkd)
            var result: [UInt32] = []
            result.reserveCapacity(string.unicodeScalars.count * 2)
            for scalar in string.unicodeScalars {
                result.append(contentsOf: decompose(scalar, compat: compat))
            }
            result = orderedByCCC(result)
            var out = String.UnicodeScalarView()
            for cp in result { if let s = Unicode.Scalar(cp) { out.append(s) } }
            return String(out)
        case .nfc, .nfkc:
            let compat = (form == .nfkc)
            var result: [UInt32] = []
            for scalar in string.unicodeScalars {
                result.append(contentsOf: decompose(scalar, compat: compat))
            }
            result = orderedByCCC(result)
            return String(compose(result, compat: compat))
        }
    }

    static func quickCheckQC(_ cp: UInt32, form: NormalizationForm) -> UInt8 {
        let ranges: [(UInt32, UInt32, UInt8)]
        switch form {
        case .nfc: ranges = UnicodeNormalizationData.nfcQC
        case .nfd: ranges = UnicodeNormalizationData.nfdQC
        case .nfkc: ranges = UnicodeNormalizationData.nfkcQC
        case .nfkd: ranges = UnicodeNormalizationData.nfkdQC
        }
        for entry in ranges {
            if entry.0 <= cp && cp <= entry.1 { return entry.2 }
        }
        return 3  // Not in table: fall back to full check
    }

    public static func isNormalized(_ string: String, to form: NormalizationForm) -> Bool {
        var allASCII = true
        for scalar in string.unicodeScalars {
            let cp = UInt32(scalar.value)
            if cp >= 0x80 { allASCII = false }
            // Early exit: any NO quick-check means the string is definitely
            // not normalized, so return false without a full normalization.
            if quickCheckQC(cp, form: form) == 2 { return false }
        }
        // Sound fast path: pure ASCII text is trivially normalized in all
        // four forms (no decompositions, no combining marks, no composition
        // opportunities). The quick check's "all Yes" is NOT a sound fast
        // path: a string can have all-Yes scalars and still need canonical
        // reordering or composition (e.g. 036E 0319, a CCC violation).
        if allASCII {
            fastPathReturns += 1
            return true
        }
        let n = normalize(string, to: form)
        return n.unicodeScalars.count == string.unicodeScalars.count &&
               zip(n.unicodeScalars, string.unicodeScalars).allSatisfy { $0.value == $1.value }
    }

    // MARK: - Streaming

    public struct StreamingNormalizer {
        public let form: NormalizationForm
        private var buffer: [UInt32] = []

        public init(form: NormalizationForm) { self.form = form }

        public mutating func push(_ chunk: String) -> String {
            for scalar in chunk.unicodeScalars { buffer.append(scalar.value) }
            return drain()
        }

        public mutating func finish() -> String {
            guard !buffer.isEmpty else { return "" }
            let str = String(String.UnicodeScalarView(buffer.compactMap { Unicode.Scalar($0) }))
            let out = UnicodeNormalization.normalize(str, to: form)
            buffer.removeAll()
            return out
        }

        public var pendingCount: Int { buffer.count }

        private mutating func drain() -> String {
            guard buffer.count > 1 else { return "" }
            var safe = 0
            for k in 1..<buffer.count where isSafeBoundary(k) { safe = k }
            guard safe > 0 else { return "" }
            let emitted = buffer[0..<safe]
            buffer.removeFirst(safe)
            let view = String.UnicodeScalarView(emitted.compactMap { Unicode.Scalar($0) }); return String(view)
        }

        private func isSafeBoundary(_ j: Int) -> Bool {
            guard j > 0 && j < buffer.count else { return false }
            let cp = buffer[j]
            if UnicodeNormalization.ccc(of: cp) != 0 { return false }
            if UnicodeNormalization.quickCheckQC(cp, form: form) != 1 { return false }
            let left = String(String.UnicodeScalarView(buffer[0..<j].compactMap { Unicode.Scalar($0) }))
            let normalized = UnicodeNormalization.normalize(left, to: form)
            return normalized.unicodeScalars.count == left.unicodeScalars.count &&
                   zip(normalized.unicodeScalars, left.unicodeScalars).allSatisfy { $0.value == $1.value }
        }
    }
}
