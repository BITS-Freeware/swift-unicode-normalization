// UnicodeNormalization — M1: decomposition + canonical ordering.

public enum NormalizationForm: Sendable {
    case nfc
    case nfd
    case nfkc
    case nfkd
}

// Internal: NFD/NFKD decomposition. NFC/NFKC (composition) lands in M2;
// they fall back to decomposition so behavior is still sane, not final.
public enum UnicodeNormalization {

    static func ccc(of cp: UInt32) -> UInt8 {
        for entry in UnicodeNormalizationData.canonicalCombiningClassRanges where entry.start <= cp && cp <= entry.end {
            return entry.value
        }
        return 0
    }

    static func isHangulSyllable(_ cp: UInt32) -> Bool {
        return 0xAC00 <= cp && cp <= 0xD7A3
    }

    static func hangulDecomposition(_ cp: UInt32) -> [UInt32]? {
        guard isHangulSyllable(cp) else { return nil }
        let s = cp - 0xAC00
        let l = 0x1100 + s / 588
        let v = 0x1160 + (s % 588) / 28
        let t = s % 28 == 0 ? nil : UInt32(0x11A8 + s % 28)
        var out = [l, v]
        if let t = t { out.append(t) }
        return out
    }

    static func decompose(_ scalar: Unicode.Scalar, compat: Bool) -> [UInt32] {
        let cp = UInt32(scalar.value)
        if let hangul = hangulDecomposition(cp) { return hangul }
        if compat, let map = UnicodeNormalizationData.compatibilityDecomposition[cp] {
            return map.flatMap { decomposeScalar($0, compat: compat) }
        }
        if let map = UnicodeNormalizationData.canonicalDecomposition[cp] {
            return map.flatMap { decomposeScalar($0, compat: compat) }
        }
        return [cp]
    }

    static func decomposeScalar(_ cp: UInt32, compat: Bool) -> [UInt32] {
        // recursion guard for safety; maps map 1 char -> chars
        let scalar = Unicode.Scalar(cp) // may be nil; UCD values are valid
        guard let scalar = scalar else { return [cp] }
        // Direct lookup on the component map
        if let hangul = hangulDecomposition(cp) { return hangul }
        if compat, let map = UnicodeNormalizationData.compatibilityDecomposition[cp] {
            return map.flatMap { decomposeScalar($0, compat: compat) }
        }
        if let map = UnicodeNormalizationData.canonicalDecomposition[cp] {
            return map.flatMap { decomposeScalar($0, compat: compat) }
        }
        return [cp]
    }

    static func orderedByCCC(_ codepoints: [UInt32]) -> [UInt32] {
        var out: [UInt32] = []
        let n = codepoints.count
        var i = 0
        while i < n {
            if ccc(of: codepoints[i]) == 0 {
                // starter
                out.append(codepoints[i])
                i += 1
                // gather the run of non-starters
                var runStart = i
                while i < n && ccc(of: codepoints[i]) > 0 { i += 1 }
                let run = Array(codepoints[runStart..<i])
                // stable sort by CCC within the run
                let indexed: [(Int, UInt32)] = run.enumerated().map { ($0.offset, $0.element) }
                let sorted = indexed.sorted { a, b in
                    let ca = ccc(of: a.1)
                    let cb = ccc(of: b.1)
                    return ca == cb ? a.0 < b.0 : ca < cb
                }
                out.append(contentsOf: sorted.map { $0.1 })
            } else {
                // standalone non-starter (shouldn't normally occur): keep
                out.append(codepoints[i])
                i += 1
            }
        }
        return out
    }

    public static func normalize(_ string: String, to form: NormalizationForm) -> String {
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
            // Decomposition + ordering; composition is M2.
            let compat = (form == .nfkc)
            var result: [UInt32] = []
            for scalar in string.unicodeScalars {
                result.append(contentsOf: decompose(scalar, compat: compat))
            }
            result = orderedByCCC(result)
            var out = String.UnicodeScalarView()
            for cp in result { if let s = Unicode.Scalar(cp) { out.append(s) } }
            return String(out)
        }
    }
}
