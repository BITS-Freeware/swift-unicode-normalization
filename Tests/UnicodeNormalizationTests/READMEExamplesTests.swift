import XCTest
import UnicodeNormalization

/// Verifies the examples in README.md against the real API.
/// If a README example stops holding, this test fails and the README must be fixed.
final class READMEExamplesTests: XCTestCase {

    // MARK: Normalization

    func testNormalizationExamples() {
        let decomposed = "e\u{0301}" // e + COMBINING ACUTE ACCENT
        let composed = UnicodeNormalization.normalize(decomposed, to: .nfc)
        XCTAssertEqual(composed, "\u{00E9}") // single precomposed é

        let back = UnicodeNormalization.normalize(composed, to: .nfd)
        XCTAssertEqual(back, decomposed)

        let ligature = "\u{FB01}" // LATIN SMALL LIGATURE FI
        XCTAssertEqual(UnicodeNormalization.normalize(ligature, to: .nfkc), "fi")
        XCTAssertEqual(UnicodeNormalization.normalize(ligature, to: .nfc), ligature)
    }

    // MARK: Quick check

    func testQuickCheckExamples() {
        XCTAssertTrue(UnicodeNormalization.isNormalized("plain ascii", to: .nfc))
        XCTAssertTrue(UnicodeNormalization.isNormalized("\u{00E9}", to: .nfc))
        XCTAssertFalse(UnicodeNormalization.isNormalized("\u{00E9}", to: .nfd))
    }

    // MARK: Streaming

    func testStreamingExample() {
        var normalizer = UnicodeNormalization.StreamingNormalizer(form: .nfc)
        var result = ""
        for chunk in ["e", "\u{0301}", "\u{00E9}"] {
            result += normalizer.push(chunk)
        }
        result += normalizer.finish()
        XCTAssertEqual(result, "\u{00E9}\u{00E9}")
    }

    // MARK: Case folding

    func testCaseFoldingExamples() {
        // U+0130 LATIN CAPITAL LETTER I WITH DOT ABOVE has no simple-fold line
        // (identity); its full fold is "i" + U+0307; its Turkic fold is "i".
        XCTAssertEqual(UnicodeNormalization.simpleCaseFold("\u{0130}"), "\u{0130}")
        XCTAssertEqual(UnicodeNormalization.fullCaseFold("\u{0130}"), "i\u{0307}")
        XCTAssertEqual(UnicodeNormalization.turkicSimpleCaseFold("I"), "\u{0131}")
        XCTAssertEqual(UnicodeNormalization.turkicFullCaseFold("i"), "i")
        XCTAssertEqual(UnicodeNormalization.nfkcCasefold("\u{FB01}"), "fi")
    }

    // MARK: Caseless matching

    func testCaselessMatchingExamples() {
        XCTAssertTrue(UnicodeNormalization.defaultCaselessMatch("Straße", "strasse"))
        XCTAssertTrue(UnicodeNormalization.canonicalCaselessMatch("\u{00E9}", "\u{00C9}"))
        XCTAssertTrue(UnicodeNormalization.compatibilityCaselessMatch("\u{FB01}", "FI"))
        XCTAssertTrue(UnicodeNormalization.identifierCaselessMatch("straße", "STRASSE"))
        XCTAssertTrue(UnicodeNormalization.caselessMatch("Straße", "strasse", .default))
    }
}
