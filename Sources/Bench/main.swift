import Foundation
import UnicodeNormalization

// Benchmark: normalize 10 MB of mixed-script text to each form and quick-check it.
// Records throughput in docs/PERF.md.

// Build a 10 MB mixed-script corpus.
func buildCorpus(targetBytes: Int) -> String {
    // Mix of Latin, Greek, Cyrillic, CJK, Arabic, and combining marks.
    let fragments: [String] = [
        "The quick brown fox jumps over the lazy dog. ",
        "αβγδεζηθικλμνξοπρσςτυφχψω ",
        "абвгдежзийклмнопрстуфхцчшщъыьэюя ",
        "日本語のテキストはUnicodeでエンコードされます。 ",
        "العربية هي لغة جميلة ومهمة في العالم. ",
        "café naïve résumé façade ",
        "e\u{0301}t\u{00E9}u\u{0308}de ",
        "ß\u{00DF}str\u{00E4}ße ",
        "\u{00B2}\u{00B3}\u{00B9} ",
        "ﬁle ﬂy ﬃ ",
        "Å\u{00C5}ngstr\u{00F6}m ",
        "Ω\u{03A9}mega ",
        "Ж\u{0416}укov ",
    ]
    var corpus = ""
    var total = 0
    var i = 0
    while total < targetBytes {
        let frag = fragments[i % fragments.count]
        corpus += frag
        total += frag.utf8.count
        i += 1
    }
    return corpus
}

func measure(_ label: String, _ body: () -> Void) -> Double {
    let start = DispatchTime.now()
    body()
    let end = DispatchTime.now()
    let seconds = Double(end.uptimeNanoseconds - start.uptimeNanoseconds) / 1_000_000_000
    print(String(format: "  %@: %.3f s", label, seconds))
    return seconds
}

let targetBytes = 10 * 1024 * 1024  // 10 MB
print("Building \(targetBytes / 1024 / 1024) MB corpus…")
let corpus = buildCorpus(targetBytes: targetBytes)
print("Corpus: \(corpus.utf8.count) bytes, \(corpus.unicodeScalars.count) scalars")
print()

// Warm up
_ = UnicodeNormalization.normalize(corpus, to: .nfc)

print("Normalizing to each form:")
let nfcTime = measure("NFC") { _ = UnicodeNormalization.normalize(corpus, to: .nfc) }
let nfdTime = measure("NFD") { _ = UnicodeNormalization.normalize(corpus, to: .nfd) }
let nfkcTime = measure("NFKC") { _ = UnicodeNormalization.normalize(corpus, to: .nfkc) }
let nfkdTime = measure("NFKD") { _ = UnicodeNormalization.normalize(corpus, to: .nfkd) }

print()
print("Quick-check (isNormalized):")
let nfcQC = measure("NFC quick-check") { _ = UnicodeNormalization.isNormalized(corpus, to: .nfc) }
let nfdQC = measure("NFD quick-check") { _ = UnicodeNormalization.isNormalized(corpus, to: .nfd) }
let nfkcQC = measure("NFKC quick-check") { _ = UnicodeNormalization.isNormalized(corpus, to: .nfkc) }
let nfkdQC = measure("NFKD quick-check") { _ = UnicodeNormalization.isNormalized(corpus, to: .nfkd) }

// Verify the quick-check fast path: pure ASCII text is trivially normalized
// in all four forms (no decompositions, no combining marks, no composition
// opportunities), so isNormalized returns true after a single scan without a
// full normalization. Note: "all-YES" is NOT a sound fast path — a string can
// have all-YES scalars and still need canonical reordering (e.g. 036E 0319).
print()
print("Quick-check fast path (pure ASCII text):")
// Pure ASCII text: every scalar is below 0x80, so the fast path fires.
let asciiText = String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 655360)
let asciiBytes = asciiText.utf8.count
let fastPathTime = measure("isNormalized fast path (pure ASCII)") { _ = UnicodeNormalization.isNormalized(asciiText, to: .nfc) }
print(String(format: "  Fast-path throughput: %.1f MB/s", Double(asciiBytes) / 1048576 / fastPathTime))
// Sanity: the fast path must agree with a full normalization.
let fastPathResult = UnicodeNormalization.isNormalized(asciiText, to: .nfc)
print("  Fast-path result: \(fastPathResult) (expected true)")
if !fastPathResult {
    print("ERROR: fast path did not return true for pure ASCII text")
    exit(1)
}

// Throughput
let mb = Double(corpus.utf8.count) / (1024 * 1024)
print()
print("Throughput (MB/s):")
print(String(format: "  NFC:  %.1f", mb / nfcTime))
print(String(format: "  NFD:  %.1f", mb / nfdTime))
print(String(format: "  NFKC: %.1f", mb / nfkcTime))
print(String(format: "  NFKD: %.1f", mb / nfkdTime))
print(String(format: "  NFC quick-check: %.1f", mb / nfcQC))
print(String(format: "  NFD quick-check: %.1f", mb / nfdQC))
print(String(format: "  NFKC quick-check: %.1f", mb / nfkcQC))
print(String(format: "  NFKD quick-check: %.1f", mb / nfkdQC))
