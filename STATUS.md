# Status

- **Current milestone:** M2 (NFC/NFKC composition) — DONE
- **Last done:** Compose() rewritten (composition-before-pending, no starter flush on blocked marks); all 20171/20171 conformance lines pass; empty expected-failures.txt; NFC(NFD(x))=NFC(x) and NFD idempotency invariants on 10,000 seeded strings pass.
- **Next step:** M3 — quick-check properties (NFC_QC, NFD_QC, NFKC_QC, NFKD_QC) and streaming normalizer.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-07: repository set up with README, AGENTS, ROADMAP and STATUS.
- 2026-12-07: M0 landed — vendored UCD 18.0.0, generated tables, harness, CI.
- 2026-12-07: M1 landed — decomposition + ordering.
- 2026-12-08: M2 — full conformance: 20171/20171; empty expected-failures.txt; invariants pass.
