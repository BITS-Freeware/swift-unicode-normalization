import XCTest
@testable import UnicodeNormalization

final class CaselessMatchingTests: XCTestCase {
    // MARK: - Default caseless matching (D145)

    func testDefaultMatchesOnCaseFold() {
        XCTAssertTrue(UnicodeNormalization.defaultCaselessMatch("ABC", "abc"))
        // Full case fold of ß is "ss", so these match under default matching.
        XCTAssertTrue(UnicodeNormalization.defaultCaselessMatch("Straße", "STRASSE"))
        // Full case fold of 0130 is "i\u{0307}", so these match.
        XCTAssertTrue(UnicodeNormalization.defaultCaselessMatch("İ", "i\u{0307}"))
        XCTAssertFalse(UnicodeNormalization.defaultCaselessMatch("abc", "abd"))
    }

    // MARK: - Where default and canonical caseless matching differ

    // "e\u{0301}" (e + combining acute, NFD) and "\u{00E9}" (é, NFC) are
    // canonically equal but in different normalization forms. Full case fold
    // alone does not compose them, so default matching says they differ;
    // canonical matching (NFC first) says they are equal.
    func testDefaultAndCanonicalDiffer() {
        let nfd = "e\u{0301}"
        let nfc = "\u{00E9}"
        // Sanity: they are canonically equal.
        XCTAssertEqual(UnicodeNormalization.normalize(nfd, to: .nfc), nfc)
        // Default (full case fold only) does not compose, so they differ.
        XCTAssertFalse(UnicodeNormalization.defaultCaselessMatch(nfd, nfc))
        // Canonical (NFC then full case fold) composes first, so they match.
        XCTAssertTrue(UnicodeNormalization.canonicalCaselessMatch(nfd, nfc))
    }

    // When both strings are already in NFC, default and canonical agree.
    func testDefaultAndCanonicalAgreeOnNormalized() {
        let a = "\u{00E9}tude"
        let b = "\u{00E9}TUDE"
        XCTAssertTrue(UnicodeNormalization.defaultCaselessMatch(a, b))
        XCTAssertTrue(UnicodeNormalization.canonicalCaselessMatch(a, b))
    }

    // MARK: - Compatibility caseless matching (D147)

    // Superscript two (U+00B2) compatibility-decomposes to "2". The full case
    // fold does not map it, so default and canonical matching do not match
    // "²" and "2"; compatibility matching (NFKC first) does.
    func testCompatibilityMatchesCompatibilityDecomposition() {
        let superscript = "\u{00B2}"
        let plain = "2"
        XCTAssertFalse(UnicodeNormalization.defaultCaselessMatch(superscript, plain))
        XCTAssertFalse(UnicodeNormalization.canonicalCaselessMatch(superscript, plain))
        XCTAssertTrue(UnicodeNormalization.compatibilityCaselessMatch(superscript, plain))
    }

    // MARK: - Identifier caseless matching (NFKC_Casefold)

    // NFKC_Casefold both compatibility-decomposes and case-folds. Superscript
    // two (U+00B2) compatibility-decomposes to "2", so "²" and "2" match under
    // identifier matching but not under default matching.
    func testIdentifierMatchesAcrossCaseAndCompatibility() {
        let superscript = "\u{00B2}"
        let plain = "2"
        XCTAssertTrue(UnicodeNormalization.identifierCaselessMatch(superscript, plain))
        // Default matching does not.
        XCTAssertFalse(UnicodeNormalization.defaultCaselessMatch(superscript, plain))
    }

    // NFKC_Casefold removes Default_Ignorable_Code_Points; the other modes do
    // not. U+034F (COMBINING GRAPHEME JOIN) is a default ignorable code point.
    func testIdentifierRemovesDefaultIgnorableCodePoints() {
        let withDICT = "a\u{034F}b"
        let plain = "ab"
        XCTAssertTrue(UnicodeNormalization.identifierCaselessMatch(withDICT, plain))
        XCTAssertFalse(UnicodeNormalization.defaultCaselessMatch(withDICT, plain))
        XCTAssertFalse(UnicodeNormalization.canonicalCaselessMatch(withDICT, plain))
        XCTAssertFalse(UnicodeNormalization.compatibilityCaselessMatch(withDICT, plain))
    }

    // MARK: - Dispatch

    func testCaselessMatchDispatch() {
        let nfd = "e\u{0301}"
        let nfc = "\u{00E9}"
        XCTAssertEqual(
            UnicodeNormalization.caselessMatch(nfd, nfc, .default),
            UnicodeNormalization.defaultCaselessMatch(nfd, nfc))
        XCTAssertEqual(
            UnicodeNormalization.caselessMatch(nfd, nfc, .canonical),
            UnicodeNormalization.canonicalCaselessMatch(nfd, nfc))
        XCTAssertEqual(
            UnicodeNormalization.caselessMatch("\u{00B2}", "2", .compatibility),
            UnicodeNormalization.compatibilityCaselessMatch("\u{00B2}", "2"))
        XCTAssertEqual(
            UnicodeNormalization.caselessMatch("\u{00B2}", "2", .identifier),
            UnicodeNormalization.identifierCaselessMatch("\u{00B2}", "2"))
    }
}
