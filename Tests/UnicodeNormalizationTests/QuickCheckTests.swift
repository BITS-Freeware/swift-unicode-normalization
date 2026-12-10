import XCTest
@testable import UnicodeNormalization

final class QuickCheckTests: XCTestCase {
    struct PRNG {
        var state: UInt64
        init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 }
        mutating func next() -> UInt64 {
            state ^= state >> 12; state ^= state << 25; state ^= state >> 27
            return state &* 0x2545F4914F6CDD1D
        }
        mutating func nextInt(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    }

    func randomString(_ rng: inout PRNG) -> String {
        var out = String.UnicodeScalarView()
        let count = 1 + rng.nextInt(24)
        let pieces = [(0x0041, 0x007A), (0x1100, 0x11FF), (0xAC00, 0xD7A3), (0x0300, 0x036F),
                      (0x0590, 0x05FF), (0x0900, 0x097F), (0x1E00, 0x1E7F),
                      (0x0340, 0x0344), (0x030A, 0x0320)]
        for _ in 0..<count {
            let p = pieces[rng.nextInt(pieces.count)]
            if let s = Unicode.Scalar(UInt32(p.0 + rng.nextInt(p.1 - p.0 + 1))) { out.append(s) }
        }
        return String(out)
    }

    func testQuickCheckAgreesWithFullCheck() {
        var rng = PRNG(seed: 0xABCD1234)
        for _ in 0..<10_000 {
            let s = randomString(&rng)
            for form in [NormalizationForm.nfc, .nfd, .nfkc, .nfkd] {
                let n = UnicodeNormalization.normalize(s, to: form)
                let expected = n.unicodeScalars.count == s.unicodeScalars.count &&
                    zip(n.unicodeScalars, s.unicodeScalars).allSatisfy { $0.value == $1.value }
                XCTAssertEqual(UnicodeNormalization.isNormalized(s, to: form), expected,
                               "quick check disagrees with full check for \(s.debugDescription)")
            }
        }
    }

    // M6: already-normalized pure ASCII text must take the quick-check fast
    // path (return true without a full normalization). Pure ASCII is trivially
    // normalized in all four forms: no decompositions, no combining marks, no
    // composition opportunities.
    func testFastPathIsTakenForPureASCIIText() {
        let ascii = String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 1024)
        for form in [NormalizationForm.nfc, .nfd, .nfkc, .nfkd] {
            UnicodeNormalization.fastPathReturns = 0
            let result = UnicodeNormalization.isNormalized(ascii, to: form)
            XCTAssertTrue(result, "pure ASCII text must be normalized in \(form)")
            XCTAssertEqual(UnicodeNormalization.fastPathReturns, 1,
                           "fast path must be taken for pure ASCII text in \(form)")
        }
    }

    // The quick check's "all Yes" is NOT a sound fast path: a string can have
    // all-Yes scalars and still need canonical reordering. 036E (CCC 230) then
    // 0319 (CCC 220) is a CCC violation; NFC must reorder to 0319 036E. Both
    // scalars are QC-Yes (unlisted in the No and Maybe tables), so the fast
    // path must NOT fire for this non-ASCII text; the full check must run and
    // return false.
    func testFastPathNotTakenForAllYESNonASCIIText() {
        let cccViolation = "\u{036E}\u{0319}"
        UnicodeNormalization.fastPathReturns = 0
        let result = UnicodeNormalization.isNormalized(cccViolation, to: .nfc)
        XCTAssertFalse(result, "CCC violation 036E 0319 must not be NFC-normalized")
        XCTAssertEqual(UnicodeNormalization.fastPathReturns, 0,
                       "fast path must not be taken for non-ASCII all-YES text")
    }

    // Control: text with a QC MAYBE scalar must NOT take the fast path; it
    // falls through to a full normalization.
    func testFastPathNotTakenForMaybeText() {
        // "e" + combining acute (U+0301) is QC MAYBE for NFC.
        let maybe = "e\u{0301}"
        UnicodeNormalization.fastPathReturns = 0
        _ = UnicodeNormalization.isNormalized(maybe, to: .nfc)
        XCTAssertEqual(UnicodeNormalization.fastPathReturns, 0,
                       "MAYBE text must fall through to full normalization")
    }
}
