# Status

- **Current milestone:** M5 (caseless matching) — DONE; M6 next
- **Last done:** M5 caseless matching: default (D145), canonical (D146), compatibility (D147), and identifier (NFKC_Casefold) matching, each with unit tests including where default and canonical differ (NFD vs NFC é). check.sh green, conformance 20171/20171.
- **Last done (M4):** case folding: simple/full/Turkic folds + NFKC_Casefold; CaseFolding.txt conformance test (C, F, S, T lines) and NFKC_Casefold derived-table test pass; F-status = full-only (simple = identity per UAX #44).
- **Next step:** M6 — performance benchmark (normalize 10 MB mixed-script text to each form + quick-check; record throughput in docs/PERF.md; quick mode in check.sh; already-normalized text must take the quick-check fast path).
- **Blocked on:** nothing.
- **CI note (2026-12-10):** the exit-143 kills on ubuntu were the compiler running out of memory on the generated tables (over 14 GB as typed dictionary literals), not a runner outage. The tables are now string literals decoded at first use (`TableDecoding.swift`), and the build takes under 0.4 GB. CI is the gate again: a red CI run is never written off as an outage without the log showing a cause outside the repository.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-07: repository set up with README, AGENTS, ROADMAP and STATUS.
- 2026-12-07: M0 landed — vendored UCD 18.0.0, generated tables, harness, CI.
- 2026-12-07: M1 landed — decomposition + ordering.
- 2026-12-08: M2 — full conformance: 20171/20171; empty expected-failures.txt; invariants pass.
- 2026-12-08: M3 quick-check — isNormalized + 10,000-string test.
- 2026-12-08: M3 streaming — StreamingNormalizer, fast path, chunked==whole for chunk sizes 1..64.
- 2026-12-10: M4 case folding — simple/full/Turkic folds + NFKC_Casefold; CaseFolding.txt + derived-table conformance tests pass; F-status = full-only (simple = identity per UAX #44); check.sh green, conformance 20171/20171.
- 2026-12-10: generated tables written as string literals; CI builds again (the kills were compiler memory, not an outage).
- 2026-12-10: CI outage (later found to be compiler memory) — 3 consecutive runs SIGTERM'd (exit 143) ~60–73s into build ("runner received a shutdown signal"); local check.sh green, so local is the gate.
- 2026-12-10: M5 caseless matching — default (D145), canonical (D146), compatibility (D147), identifier (NFKC_Casefold) + dispatch; 7 unit tests incl. where default and canonical differ; check.sh green, conformance 20171/20171.
