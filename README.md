# swift-unicode-normalization

Unicode normalization and case folding for Swift that behave the same everywhere: the four normalization forms (NFC, NFD, NFKC, and NFKD), quick checks, streaming normalization, default and Turkic case folding, `NFKC_Casefold`, and caseless matching, held to the Unicode Consortium's `NormalizationTest.txt` and `CaseFolding.txt` for one pinned Unicode version (18.0.0). No dependencies. Works on macOS, iOS, and Linux.

Status: 0.1.1. See `ROADMAP.md` and `STATUS.md`. License: MIT.

## Requirements

- Swift 5.10 or later (the package builds with the Swift preinstalled on the CI runner images).
- No third-party dependencies. The library uses only the Swift standard library and the Foundation APIs that exist on Linux.

## Installation

Add the package to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/BITS-Freeware/swift-unicode-normalization.git", from: "0.1.1")
],
targets: [
    .target(name: "MyTarget", dependencies: [
        .product(name: "UnicodeNormalization", package: "swift-unicode-normalization"),
    ]),
]
```

Then import it:

```swift
import UnicodeNormalization
```

## Normalization

`UnicodeNormalization.normalize(_:to:)` returns a new string in the requested form. The four forms are `NormalizationForm.nfc`, `.nfd`, `.nfkc`, and `.nfkd`.

```swift
import UnicodeNormalization

let decomposed = "é" // "e" + U+0301 COMBINING ACUTE ACCENT
let composed = UnicodeNormalization.normalize(decomposed, to: .nfc)
// composed == "é" (single precomposed scalar)

let back = UnicodeNormalization.normalize(composed, to: .nfd)
// back == decomposed
```

NFC and NFD are canonical forms (they reorder and compose/decompose canonically). NFKC and NFKD additionally apply compatibility decompositions, so they also fold things like ligatures and fullwidth characters:

```swift
let ligature = "ﬁ" // U+FB01 LATIN SMALL LIGATURE FI
UnicodeNormalization.normalize(ligature, to: .nfkc) // "fi"
UnicodeNormalization.normalize(ligature, to: .nfc)  // "ﬁ" (unchanged)
```

## Quick check

`UnicodeNormalization.isNormalized(_:to:)` reports whether a string is already in the given form without necessarily doing a full normalization. It is sound: it returns `true` only when the string is actually in the form, and `false` only when it is definitely not.

```swift
UnicodeNormalization.isNormalized("plain ascii", to: .nfc) // true (fast path)
UnicodeNormalization.isNormalized("é", to: .nfc)           // true
UnicodeNormalization.isNormalized("é", to: .nfd)           // false
```

The fast path is taken for pure-ASCII text and for any string containing a scalar whose quick-check is definitively NO; everything else is verified by a full normalization.

## Streaming normalization

`StreamingNormalizer` normalizes text that arrives in chunks, emitting output as soon as it is safe to do so. The output of pushing all the chunks and calling `finish()` is identical to normalizing the whole string at once.

```swift
import UnicodeNormalization

var normalizer = UnicodeNormalization.StreamingNormalizer(form: .nfc)
var result = ""
for chunk in ["e", "\u{0301}", "é"] {
    result += normalizer.push(chunk)
}
result += normalizer.finish()
// result == "éé"
```

Use this when the input is produced incrementally (a network stream, a file reader) and you want to start normalizing before the whole input is available.

## Case folding

Case folding maps a string to a form that is stable under case changes, for caseless comparison. The library provides the simple and full folds, the Turkic variants (which treat `i`/`İ` and `I`/`ı` correctly), and `NFKC_Casefold`:

```swift
import UnicodeNormalization

UnicodeNormalization.simpleCaseFold("İ")     // "İ" (no simple fold; identity)
UnicodeNormalization.fullCaseFold("İ")       // "i\u{0307}" (i + combining dot above)
UnicodeNormalization.turkicSimpleCaseFold("I") // "ı" (dotless i)
UnicodeNormalization.turkicFullCaseFold("i")   // "i"
UnicodeNormalization.nfkcCasefold("ﬁ")      // "fi"
```

## Caseless matching

`caselessMatch(_::_:)` compares two strings case-insensitively in one of four modes, and there are convenience functions for each mode:

```swift
import UnicodeNormalization

UnicodeNormalization.defaultCaselessMatch("Straße", "strasse")   // true
UnicodeNormalization.canonicalCaselessMatch("é", "É")           // true
UnicodeNormalization.compatibilityCaselessMatch("ﬁ", "FI")      // true
UnicodeNormalization.identifierCaselessMatch("straße", "STRASSE") // true

// Or pick the mode explicitly:
UnicodeNormalization.caselessMatch("Straße", "strasse", .default) // true
```

The modes differ in what they fold before comparing:

- `.default` (D145) — default caseless matching.
- `.canonical` (D146) — canonical caseless matching.
- `.compatibility` (D147) — compatibility caseless matching.
- `.identifier` — identifier matching, using `NFKC_Casefold`.

## Testing

Run the full test suite (unit tests plus the Unicode conformance harness):

```sh
swift test
```

Run the performance benchmark:

```sh
swift run -c release Bench
```

Or run the quick check (build + benchmark, no full test suite):

```sh
scripts/check.sh --quick
```

## License

MIT. See `LICENSE`.
