# 0002 — quickCheckQC default and the isNormalized fast path

## Context

The generated quick-check tables list only the NO and MAYBE ranges; every
other code point is unlisted. UAX #15 §16.5 says an unlisted code point
reports YES, so a "correct" `quickCheckQC` would return YES (1) for them.
But the streaming `isSafeBoundary` guard uses `quickCheckQC != 1` as a
conservative "this scalar might compose across the boundary" test, and a
YES default makes that guard a no-op for every unlisted scalar — which
broke `StreamingNormalizer` (768 failures in `testChunkedEqualsWhole`).

Separately, `isNormalized` had a fast path `if !anyMaybe { return true }`
that was unsound: a string of all-YES scalars can still need canonical
reordering or composition (e.g. `036E 0319`, a CCC violation).

## Decision

- `quickCheckQC` returns MAYBE (3) for unlisted code points, not YES (1).
  This is the conservative, streaming-safe choice. It is not the literal
  UAX #15 default, but it is sound: MAYBE only ever forces a full check,
  never a wrong answer. The quick-check tables remain the source of truth
  for NO and MAYBE; the default is a safety net.
- `isNormalized` fast path is now two sound shortcuts only: (a) any NO
  quick-check → return false early, and (b) pure-ASCII text → return true
  (no decompositions, marks, or composition opportunities). All other text
  falls through to a full `normalize()` + scalar compare. "All Yes" is NOT
  a sound fast path and is not used.
- `normalize()` has no fast path: it always does the full work.

## Consequences

- Streaming is correct and conservative: unlisted scalars are treated as
  MAYBE, so the boundary guard never emits a chunk that would compose
  across the boundary.
- `isNormalized` is sound: the fast path only returns true for pure ASCII
  and only returns false on a definitive NO; everything else is verified
  by a full normalization.
- The quick-check throughput for NFD/NFKC/NFKD on precomposed text is
  dominated by the NO early-exit (see `docs/PERF.md`); the MAYBE default
  does not hurt the common case.
