import XCTest
@testable import UnicodeNormalization

final class TableDecodingTests: XCTestCase {
    func testMapRecords() {
        let t = TableDecoding.map("00A8:0020,0308\n00AD:\n0041:0061\n")
        XCTAssertEqual(t[0x00A8], [0x0020, 0x0308])
        XCTAssertEqual(t[0x00AD], [])
        XCTAssertEqual(t[0x0041], [0x0061])
        XCTAssertEqual(t.count, 3)
    }

    func testPairRecordsTake64BitKeys() {
        let t = TableDecoding.pairs("0000004100000300:00C0")
        XCTAssertEqual(t[0x0000_0041_0000_0300], 0x00C0)
    }

    func testSetAndRangeRecords() {
        XCTAssertEqual(TableDecoding.set("0958\n2ADC"), [0x0958, 0x2ADC])
        let r = TableDecoding.ranges("0300-0314:E6\n1D16D-1D16D:E2")
        XCTAssertEqual(r.count, 2)
        XCTAssertEqual(r[1].0, 0x1D16D)
        XCTAssertEqual(r[1].1, 0x1D16D)
        XCTAssertEqual(r[0].2, 0xE6)
    }

    /// Spot checks against UnicodeData.txt and CaseFolding.txt, so a broken
    /// generator or decoder fails here and not only deep in conformance.
    func testGeneratedTablesDecode() {
        XCTAssertEqual(UnicodeNormalizationData.canonicalDecomposition[0x00C0], [0x0041, 0x0300])
        XCTAssertEqual(UnicodeNormalizationData.compatibilityDecomposition[0x00BD], [0x0031, 0x2044, 0x0032])
        XCTAssertEqual(UnicodeNormalizationData.compositionTable[0x0000_0041_0000_0300], 0x00C0)
        XCTAssertTrue(UnicodeNormalizationData.compositionExclusions.contains(0x0958))
        XCTAssertEqual(UnicodeNormalizationData.fullCaseFolding[0x00DF], [0x0073, 0x0073])
        XCTAssertEqual(UnicodeNormalizationData.nfkcCasefold[0x00AD], [])
        XCTAssertTrue(UnicodeNormalizationData.canonicalCombiningClassRanges.contains {
            $0.start <= 0x0301 && 0x0301 <= $0.end && $0.value == 230
        })
    }
}
