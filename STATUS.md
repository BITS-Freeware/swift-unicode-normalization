# Status

- **Current milestone:** M2 (NFC/NFKC composition)
- **Last done:** Rewrote compose() — composition now attempted for every pending mark whose CCC is higher than pending max or pending is empty; blocked rule no longer flushes the starter (only cc==0 starts a new starter). All 20171/20171 conformance lines pass (Part1 17154, Part2 2004, Part3 194, Part4 735, Part0 46, Part5 38). Empty expected-failures.txt. scripts/check.sh passes.
- **Next step:** Commit the M2 fix and push; then M3 (quick-check tables + fast path).
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-07: repository set up with README, AGENTS, ROADMAP and STATUS.
- 2026-12-07: M0 landed — vendored UCD 18.0.0, generated tables, harness, CI.
- 2026-12-07: M1 landed — decomposition + ordering.
- 2026-12-08: M2 — full conformance: 20171/20171 lines pass; empty expected-failures.txt.
