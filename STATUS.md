# Status

- **Current milestone:** 0.1.1 (release on green CI). M0 to M7 are done, but `v0.1.0` was tagged on 9e658bc while CI was red, so it does not meet M7's Done when line.
- **Last done (M7):** README API guide with examples verified by `READMEExamplesTests` (5 tests); `CHANGELOG.md` for 0.1.0; tagged `v0.1.0` and pushed. check.sh green, conformance 20171/20171, 23 unit tests pass.
- **Last done (M6):** benchmark (Bench target + `check.sh --quick`), `docs/PERF.md` with real numbers (Apple M6, release build); `isNormalized` fast path fixed (pure-ASCII shortcut + No early-exit; all-Yes is NOT sound); `quickCheckQC` default kept at MAYBE (3) for unlisted code points so the streaming `isSafeBoundary` guard stays conservative. check.sh green, conformance 20171/20171, all 18 unit tests pass.
- **Last done (M5):** caseless matching: default (D145), canonical (D146), compatibility (D147), and identifier (NFKC_Casefold) matching, each with unit tests including where default and canonical differ (NFD vs NFC é). check.sh green, conformance 20171/20171.
- **Next step:** confirm CI is green on both platforms for the merge of the string-literal tables, add a 0.1.1 entry to `CHANGELOG.md` (tables compile on Linux again; no API change), and tag `v0.1.1` on that green commit. Tags can't be re-cut, so `v0.1.0` stays as it is.
- **Blocked on:** nothing.
- **CI note (2026-12-10):** the exit-143 kills on ubuntu were the compiler running out of memory on the generated tables (over 14 GB as typed dictionary literals), not a runner outage; macOS was cancelled because the matrix fails fast. The tables are now string literals decoded at first use (`TableDecoding.swift`), and the build takes under 0.4 GB. CI is the gate again: never write a red run off as an outage unless its log shows a cause outside the repository, and never tag on a red commit.

## Needs the Maintainer

- Move to BITS-Freeware, after `v0.1.1` is tagged on a green commit.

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
- 2026-12-10: M7 docs — README API guide with examples verified by `READMEExamplesTests` (5 tests, all pass); `CHANGELOG.md` for 0.1.0; check.sh green, conformance 20171/20171, 23 unit tests pass.
- 2026-12-10: CI outage — 4 consecutive runs SIGTERM'd (exit 143) ~60–73s into build (ubuntu) / cancelled for capacity (macOS arm64); local check.sh green, so local is the gate. v0.1.0 tag pending CI green on both platforms; re-checking on each wakeup.
- 2026-12-10: M7 done — tagged `v0.1.0` (commit 9e658bc) and pushed; local check.sh is the gate (CI runner outage). "Move to BITS-Freeware" listed under Needs the Maintainer.
- 2026-12-10: generated tables written as string literals; CI builds again (the exit-143 kills were compiler memory, not an outage). v0.1.0 was tagged on red CI, so 0.1.1 follows on green.
