# Status

- **Current milestone:** M6 (performance) — DONE; M7 next
- **Last done (M6):** benchmark (Bench target + `check.sh --quick`), `docs/PERF.md` with real numbers (Apple M6, release build); `isNormalized` fast path fixed (pure-ASCII shortcut + No early-exit; all-Yes is NOT sound); `quickCheckQC` default kept at MAYBE (3) for unlisted code points so the streaming `isSafeBoundary` guard stays conservative. check.sh green, conformance 20171/20171, all 18 unit tests pass.
- **Last done (M5):** caseless matching: default (D145), canonical (D146), compatibility (D147), and identifier (NFKC_Casefold) matching, each with unit tests including where default and canonical differ (NFD vs NFC é). check.sh green, conformance 20171/20171.
- **Next step:** M7 — final review, README polish, tag, and move to BITS-Freeware.
- **Blocked on:** nothing.
- **CI note (2026-12-10):** GitHub-hosted ubuntu runners are being SIGTERM'd (exit 143) ~60–73s into the build; a prior run logged "The runner has received a shutdown signal." Three consecutive runs (48140830143, 48454483886, 48456079230) all failed this way. Local `check.sh` is fully green (clean regenerate, build, all tests, conformance 20171/20171), so local checks are the gate until the runner outage clears.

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
- 2026-12-10: CI outage — 3 consecutive runs SIGTERM'd (exit 143) ~60–73s into build ("runner received a shutdown signal"); local check.sh green, so local is the gate.
- 2026-12-10: M5 caseless matching — default (D145), canonical (D146), compatibility (D147), identifier (NFKC_Casefold) + dispatch; 7 unit tests incl. where default and canonical differ; check.sh green, conformance 20171/20171.
- 2026-12-10: M6 performance — Bench target + `check.sh --quick`; `docs/PERF.md` with real numbers (NFC 12.6 MB/s, NFD 17.1, NFKC 12.5, NFKD 16.8, fast path 32.7); `isNormalized` fast path fixed (pure-ASCII + No early-exit); `quickCheckQC` default kept at MAYBE for streaming safety; check.sh green, conformance 20171/20171, all 18 unit tests pass.
