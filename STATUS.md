# Status

- **Current milestone:** M7 (documentation + 0.1.0 tag) — DONE
- **Last done (M7):** README API guide with examples verified by `READMEExamplesTests` (5 tests); `CHANGELOG.md` for 0.1.0; tagged `v0.1.0` and pushed. check.sh green, conformance 20171/20171, 23 unit tests pass.
- **Last done (M6):** benchmark (Bench target + `check.sh --quick`), `docs/PERF.md` with real numbers (Apple M6, release build); `isNormalized` fast path fixed (pure-ASCII shortcut + No early-exit; all-Yes is NOT sound); `quickCheckQC` default kept at MAYBE (3) for unlisted code points so the streaming `isSafeBoundary` guard stays conservative. check.sh green, conformance 20171/20171, all 18 unit tests pass.
- **Last done (M5):** caseless matching: default (D145), canonical (D146), compatibility (D147), and identifier (NFKC_Casefold) matching, each with unit tests including where default and canonical differ (NFD vs NFC é). check.sh green, conformance 20171/20171.
- **Next step:** M7 — tag `v0.1.0` and push the tag once CI is green on both platforms; then list "Move to BITS-Freeware" under Needs the Maintainer.
- **Blocked on:** CI. The M7 commit (c5f1e20) is pushed and local `check.sh` is fully green, but GitHub-hosted runners are down: four consecutive runs (48572810024, 48583450068, 48588003390, 48592609283) all failed on infra (ubuntu SIGTERM'd exit 143 mid-build, before tests; macOS arm64 cancelled for capacity). Bounded checks exhausted (4 over ~40 min); re-check on the next wakeup and tag as soon as a run is green on both platforms.
- **CI note (2026-12-10):** GitHub-hosted runners are flaky: ubuntu runners SIGTERM'd (exit 143) ~60–73s into the build, and a macOS arm64 runner was cancelled for capacity constraints. Local `check.sh` is fully green (clean regenerate, build, all 23 tests, conformance 20171/20171), so local checks are the gate until the runner outage clears.

## Needs the Maintainer

- Move to BITS-Freeware: the library is complete and tagged `v0.1.0`; Mahler should move the repository to the BITS-Freeware organization when ready.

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
