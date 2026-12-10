# Status

- **Current milestone:** M4 (case folding) — DONE; M5 next
- **Last done:** M4 case folding: simple/full/Turkic folds + NFKC_Casefold; CaseFolding.txt conformance test (C, F, S, T lines) and NFKC_Casefold derived-table test pass; F-status = full-only (simple = identity per UAX #44); check.sh green, conformance 20171/20171.
- **Last done (M3):** quick-check `isNormalized(_:to:)` added with per-form QC tables and a 10,000-string agree-with-full-check test; String equality rewritten to scalar-wise comparison.
- **Next step:** M5 — caseless matching (default, canonical, compatibility, identifier with NFKC_Casefold).
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-07: repository set up with README, AGENTS, ROADMAP and STATUS.
- 2026-12-07: M0 landed — vendored UCD 18.0.0, generated tables, harness, CI.
- 2026-12-07: M1 landed — decomposition + ordering.
- 2026-12-08: M2 — full conformance: 20171/20171; empty expected-failures.txt; invariants pass.
- 2026-12-08: M3 quick-check — isNormalized + 10,000-string test.
- 2026-12-08: M3 streaming — StreamingNormalizer, fast path, chunked==whole for chunk sizes 1..64.
