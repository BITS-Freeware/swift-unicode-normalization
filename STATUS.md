# Status

- **Current milestone:** M3 (quick check + streaming) — DONE; M4 next
- **Last done:** Compose() rewritten (composition-before-pending, no starter flush on blocked marks); all 20171/20171 conformance lines pass; empty expected-failures.txt; NFC(NFD(x))=NFC(x) and NFD idempotency invariants on 10,000 seeded strings pass.
- **Last done (M3):** quick-check `isNormalized(_:to:)` added with per-form QC tables and a 10,000-string agree-with-full-check test; String equality rewritten to scalar-wise comparison.
- **Next step:** M4 — case folding (Simple/default, Turkic, NFKC_Casefold).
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
