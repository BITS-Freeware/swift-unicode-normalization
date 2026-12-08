import XCTest
@testable import UnicodeNormalization

final class InvariantTests: XCTestCase {
    // Seeded PRNG (xorshift64*) for reproducible randomized testing.
    struct PRNG {
        var state: UInt64
        init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 }
        mutating func next() -> UInt64 {
            state ^= state >> 12; state ^= state << 25; state ^= state >> 27
            return state &* 0x2545F4914F6CDD1D
        }
        mutating func nextInt(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    }

    // Build a string from a mix of Hangul, combining marks, singletons, exclusions.
    func randomString(_ rng: inout PRNG) -> String {
        var out = String.UnicodeScalarView()
        let count = 1 + rng.nextInt(24)
        let pieces = [
            (0x0041, 0x007A),   // basic latin
            (0x1100, 0x11FF),   // hangul jamo
            (0xAC00, 0xD7A3),   // hangul syllables
            (0x0300, 0x036F),   // combining diacritics
            (0x0590, 0x05FF),   // arabic-ish
            (0x0B00, 0x0BFF), // devanagari-ish
            (0x0900, 0x097F),   // devanagari
            (0x1E00, 0x1E7F),   // latin ext
            (0x1D16D, 0x1D16D), // singleton
            (0x1D16E, 0x1D16E),
            (0x0340, 0x0340),   // exclusion
            (0x0344, 0x0344),
        ]
        for _ in 0..<count {
            let p = pieces[rng.nextInt(pieces.count)]
            let cp = UInt32(p.0 + rng.nextInt(p.1 - p.0 + 1))
            if let s = Unicode.Scalar(cp) { out.append(s) }
        }
        return String(out)
    }

    func testNFCOfNFDEqualsNFC() {
        var rng = PRNG(seed: 0xDEADBEEF)
        for _ in 0..<10_000 {
            let s = randomString(&rng)
            let nfc = UnicodeNormalization.normalize(s, to: .nfc)
            let nfd = UnicodeNormalization.normalize(s, to: .nfd)
            let nfcOfNfd = UnicodeNormalization.normalize(nfd, to: .nfc)
            XCTAssertEqual(nfcOfNfd, nfc, "NFC(NFD(x)) != NFC(x) for \(s.debugDescription)")
        }
    }

    func testNFDIsIdempotent() {
        var rng = PRNG(seed: 0x1234ABCD)
        for _ in 0..<10_000 {
            let s = randomString(&rng)
            let nfd = UnicodeNormalization.normalize(s, to: .nfd)
            XCTAssertEqual(UnicodeNormalization.normalize(nfd, to: .nfd), nfd)
        }
    }
}
