import XCTest
@testable import UnicodeNormalization

final class ConformanceTests: XCTestCase {
    private func dataFile() throws -> URL {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return root.appendingPathComponent("Tests/Conformance/NormalizationTest.txt")
    }

    struct Case { let part: String; let lineNo: Int; let source: String; let expected: [String] }

    private func parseCol(_ s: String) -> String {
        return s.split(separator: " ").compactMap { UInt32($0, radix: 16) }.compactMap { Unicode.Scalar($0) }.reduce(String.init()) {
            $0 + String($1)
        }
    }

    private func loadCases() throws -> [Case] {
        var cases: [Case] = []
        var part = "Part0"
        let lines = try String(contentsOf: dataFile(), encoding: .utf8).components(separatedBy: .newlines)
        for (idx, raw) in lines.enumerated() {
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("@Part") {
                part = trimmed.components(separatedBy: .whitespaces)[0]
                continue
            }
            if trimmed.hasPrefix("#") || trimmed.isEmpty { continue }
            let noComment = String(raw.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false).first ?? "")
            let cols = noComment.split(separator: ";", omittingEmptySubsequences: false).map { String($0).trimmingCharacters(in: .whitespaces) }
            if cols.isEmpty || cols[0].isEmpty { continue }
            let source = parseCol(cols[0])
            let exp = Array(cols.dropFirst().prefix(4)).map(parseCol)
            cases.append(Case(part: part, lineNo: idx + 1, source: source, expected: exp))
        }
        return cases
    }

    func testConformanceHarness() throws {
        let cases = try loadCases()
        XCTAssertGreaterThan(cases.count, 0)

        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let expectedFailuresFile = root.appendingPathComponent("Tests/Conformance/expected-failures.txt")
        var expectedFailures: Set<Int> = []
        if let raw = try? String(contentsOf: expectedFailuresFile, encoding: .utf8) {
            for line in raw.components(separatedBy: .newlines) {
                let digits = line.components(separatedBy: .whitespaces).first ?? ""
                if let n = Int(digits) { expectedFailures.insert(n) }
            }
        }

        var counts: [String: Int] = [:]
        var cleared: [Int] = []
        var unlistedFailures: [Int] = []
        for testCase in cases {
            let forms: [NormalizationForm] = [.nfc, .nfd, .nfkc, .nfkd]
            var allPass = true
            for (i, exp) in testCase.expected.enumerated() where i < forms.count {
                let actual = UnicodeNormalization.normalize(testCase.source, to: forms[i])
                if Array(actual.unicodeScalars) != Array(exp.unicodeScalars) { allPass = false; break }
            }
            if allPass {
                counts[testCase.part, default: 0] += 1
                if expectedFailures.contains(testCase.lineNo) {
                    cleared.append(testCase.lineNo)
                }
            } else if !expectedFailures.contains(testCase.lineNo) {
                unlistedFailures.append(testCase.lineNo)
            }
        }
        print("Conformance pass counts per part: \(counts) (total: \(counts.values.reduce(0, +))/\(cases.count))")
        var failing: [Int] = []
        for testCase in cases {
            let forms: [NormalizationForm] = [.nfc, .nfd, .nfkc, .nfkd]
            var allPass = true
            for (i, exp) in testCase.expected.enumerated() where i < forms.count {
                let actual = UnicodeNormalization.normalize(testCase.source, to: forms[i])
                if Array(actual.unicodeScalars) != Array(exp.unicodeScalars) { allPass = false; break }
            }
            if !allPass { failing.append(testCase.lineNo) }
        }
        if ProcessInfo.processInfo.environment["DUMP_EXPECTED_FAILURES"] != nil {
            let out = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Tests/Conformance/expected-failures.txt")
            try? failing.sorted().map { "\($0)" }.joined(separator: "\n").write(to: out, atomically: true, encoding: .utf8)
        }
        if !cleared.isEmpty {
            XCTFail("listed failing lines now pass; remove them from expected-failures.txt: \(cleared)")
        }
        XCTAssertTrue(unlistedFailures.isEmpty, "unlisted failing lines: \(unlistedFailures.prefix(10))")
    }
}
