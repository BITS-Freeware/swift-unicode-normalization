# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.1] - 2026-12-10

### Changed

- The generated Unicode tables are now string literals decoded at load
  (`TableDecoding.swift`) instead of large array literals, so they compile
  within the memory budget on Linux CI. No API change.

[0.1.1]: https://github.com/BITS-Freeware/swift-unicode-normalization/releases/tag/v0.1.1

## [0.1.0] - 2026-12-10

First public release.

### Added

- Unicode normalization: NFC, NFD, NFKC and NFKD, held to the Unicode
  Consortium's `NormalizationTest.txt` for Unicode 18.0.0 (20171/20171
  conformance lines pass).
- Quick check: `isNormalized(_:to:)` with a sound fast path (pure-ASCII
  shortcut and a definitive NO early-exit).
- Streaming normalization: `StreamingNormalizer` that emits output as soon
  as it is safe, with chunked output equal to whole-string output.
- Case folding: simple and full folds, the Turkic variants, and
  `NFKC_Casefold`, held to `CaseFolding.txt`.
- Caseless matching: default (D145), canonical (D146), compatibility (D147)
  and identifier (NFKC_Casefold) modes, plus a `caselessMatch` dispatcher.
- A performance benchmark (`Bench` target) and a `--quick` mode in
  `scripts/check.sh`; results recorded in `docs/PERF.md`.
- A README API guide with examples verified by `READMEExamplesTests`.

### Notes

- No dependencies. The library uses only the Swift standard library and the
  Foundation APIs that exist on Linux, so it builds on macOS, iOS, and Linux.
- The generated tables are checked in and verified against the vendored UCD
  by `scripts/check.sh`.

[0.1.0]: https://github.com/BITS-Freeware/swift-unicode-normalization/releases/tag/v0.1.0
