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
}
