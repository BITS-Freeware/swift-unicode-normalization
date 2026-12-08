import XCTest
@testable import UnicodeNormalization

final class StreamingTests: XCTestCase {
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
                      (0x0590, 0x05FF), (0x0900, 0x097F), (0x1E00, 0x1E7F)]
        for _ in 0..<count {
            let p = pieces[rng.nextInt(pieces.count)]
            if let s = Unicode.Scalar(UInt32(p.0 + rng.nextInt(p.1 - p.0 + 1))) { out.append(s) }
        }
        return String(out)
    }

    func testChunkedEqualsWhole() {
        var rng = PRNG(seed: 0x11223344)
        for _ in 0..<200 {
            let s = randomString(&rng)
            for form in [NormalizationForm.nfc, .nfd, .nfkc, .nfkd] {
                let whole = UnicodeNormalization.normalize(s, to: form)
                var scalars = s.unicodeScalars
                let scalarsArray = Array(scalars)
                for chunkSize in 1...64 {
                    var normalizer = UnicodeNormalization.StreamingNormalizer(form: form)
                    var pieces: [String] = []
                    var i = 0
                    while i < scalarsArray.count {
                        let end = min(i + chunkSize, scalarsArray.count)
                        let chunk = String(String.UnicodeScalarView(scalarsArray[i..<end]))
                        pieces.append(normalizer.push(chunk))
                        i = end
                    }
                    pieces.append(normalizer.finish())
                    let streamed = String(pieces.joined().unicodeScalars)
                    XCTAssertEqual(streamed.unicodeScalars.count, whole.unicodeScalars.count,
                                   "chunk size \(chunkSize) length mismatch for \(s.debugDescription)")
                    XCTAssertEqual(streamed.unicodeScalars.map { $0.value }, whole.unicodeScalars.map { $0.value },
                                   "chunk size \(chunkSize) mismatch for \(s.debugDescription)")
                }
            }
        }
    }
}
