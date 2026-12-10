import XCTest
@testable import UnicodeNormalization

final class CaseFoldingTests: XCTestCase {
    private func parseLines() -> [(cp: UInt32, status: String, mapping: [UInt32])] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("Tests/Conformance/CaseFolding.txt")
        let text = try! String(contentsOf: url, encoding: .utf8)
        var out: [(UInt32, String, [UInt32])] = []
        for line in text.components(separatedBy: .newlines) {
            let stripped = line.split(separator: "#", maxSplits: 1).first.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? ""
            if stripped.isEmpty { continue }
            let parts = stripped.split(separator: ";", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count >= 2 else { continue }
            guard let cp = UInt32(parts[0], radix: 16) else { continue }
            let status = parts[1].split(separator: " ").first.map(String.init) ?? ""
            let mapping = parts.count > 2 && !parts[2].isEmpty
                ? parts[2].split(separator: " ").compactMap { UInt32($0, radix: 16) }
                : []
            out.append((cp, status, mapping))
        }
        return out
    }

    func testCaseFoldingFile() throws {
        let lines = parseLines()
        XCTAssertGreaterThan(lines.count, 1000)
        var checked = 0
        for (cp, status, mapping) in lines {
            let s = Unicode.Scalar(cp)!
            let str = String(s)
            if status == "C" || status == "S" {
                XCTAssertEqual(UnicodeNormalization.simpleCaseFold(str),
                               String(String.UnicodeScalarView(mapping.compactMap { Unicode.Scalar($0) })),
                               "simple fold of U+\(String(format: "%04X", cp))")
                checked += 1
            }
            if status == "C" || status == "F" {
                XCTAssertEqual(UnicodeNormalization.fullCaseFold(str),
                               String(String.UnicodeScalarView(mapping.compactMap { Unicode.Scalar($0) })),
                               "full fold of U+\(String(format: "%04X", cp))")
                checked += 1
            }
            if status == "T" {
                XCTAssertEqual(UnicodeNormalization.turkicSimpleCaseFold(str),
                               String(String.UnicodeScalarView(mapping.compactMap { Unicode.Scalar($0) })),
                               "turkic simple fold of U+\(String(format: "%04X", cp))")
                checked += 1
            }
        }
        XCTAssertGreaterThan(checked, 1500)
    }

    func testNFKCCasefoldMatchesDerivedTable() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let url = root.appendingPathComponent("Tests/Conformance/DerivedNormalizationProps.txt")
        let text = try! String(contentsOf: url, encoding: .utf8)
        let start = text.range(of: "# Derived Property:   NFKC_Casefold")!.lowerBound
        let after = text.index(start, offsetBy: 1)
        let end = text.range(of: "# Derived Property:", range: after..<text.endIndex)!.lowerBound
        let block = text[start..<end]
        var checked = 0
        for line in block.components(separatedBy: .newlines) {
            if line.hasPrefix("#") { continue }
            let stripped = line.split(separator: "#", maxSplits: 1).first.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? ""
            if stripped.isEmpty { continue }
            let parts = stripped.split(separator: ";", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count >= 3 else { continue }
            let rng = parts[0]
            let mapping = parts[2]
            let lo: UInt32
            let hi: UInt32
            if let dotDot = rng.range(of: "..") {
                lo = UInt32(rng[rng.startIndex..<dotDot.lowerBound], radix: 16)!
                hi = UInt32(rng[dotDot.upperBound...], radix: 16)!
            } else {
                lo = UInt32(rng, radix: 16)!
                hi = lo
            }
            let expected: [UInt32] = mapping.isEmpty ? [] : mapping.split(separator: " ").compactMap { UInt32($0, radix: 16) }
            for cp in lo...hi {
                guard let scalar = Unicode.Scalar(cp) else { continue }
                let str = String(scalar)
                let folded = UnicodeNormalization.nfkcCasefold(str)
                let foldedScalars = Array(folded.unicodeScalars.map { $0.value })
                XCTAssertEqual(foldedScalars, expected,
                               "NFKC_Casefold of U+\(String(format: "%04X", cp))")
                checked += 1
            }
        }
        XCTAssertGreaterThan(checked, 10_000)
    }

    func testTurkicCaseFoldingSpecifics() {
        XCTAssertEqual(UnicodeNormalization.turkicSimpleCaseFold("I"), "ı")  // 0049 -> 0131
        XCTAssertEqual(UnicodeNormalization.turkicSimpleCaseFold("İ"), "i")  // 0130 -> 0069
        XCTAssertEqual(UnicodeNormalization.simpleCaseFold("I"), "i")
        XCTAssertEqual(UnicodeNormalization.simpleCaseFold("İ"), "İ")  // 0130 is F-only: simple = identity
        XCTAssertEqual(UnicodeNormalization.fullCaseFold("İ"), "i\u{0307}")  // 0130 F -> 0069 0307
    }
}
