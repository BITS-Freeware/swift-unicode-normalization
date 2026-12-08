# Status

- **Current milestone:** M2 (NFC/NFKC composition)
- **Last done:** Composition algorithm (Hangul + table lookup) with Full_Composition_Exclusion filtering; expected-failures.txt re-derived (12027 lines). 8144/20171 lines pass (Part1 5888, Part2 1416, Part3 97, Part4 725, Part0 18).
- **Next step:** Tighten remaining composition cases to empty expected-failures.txt; M2 done when list is empty and randomized invariants pass.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-07: repository set up with README, AGENTS, ROADMAP and STATUS.
- 2026-12-07: M0 landed — vendored UCD 18.0.0, generated tables, harness, CI.
- 2026-12-07: M1 landed — decomposition + ordering; expected-failures list regenerated (13793 lines).
- 2026-12-08: M2 landed — composition (NFC/NFKC) with Full_Composition_Exclusion handling; expected-failures list regenerated (12027 lines).
