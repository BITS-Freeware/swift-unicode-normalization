# Status

- **Current milestone:** M1 (decomposition, green)
- **Last done:** NFD/NFKD with Hangul decomposition, canonical ordering; 6377/20171 lines pass (Part1 4865, Part2 1402, Part3 97, Part4 13).
- **Next step:** M2 (canonical composition algorithm, NFC/NFKC) per `ROADMAP.md`.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-07: repository set up with README, AGENTS, ROADMAP and STATUS.
- 2026-12-07: M0 landed — vendored UCD 18.0.0, generated tables, harness, CI.
- 2026-12-07: M1 landed — decomposition + ordering; expected-failures list regenerated (13793 lines).
