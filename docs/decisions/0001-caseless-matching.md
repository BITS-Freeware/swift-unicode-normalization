# 0001 — Caseless matching definitions

## Context

M5 of the roadmap requires default, canonical, and compatibility caseless
matching (UAX #44, D145 to D147) plus identifier caseless matching using
`NFKC_Casefold`. UAX #44 defines these as "compare after applying the matching
transform to each operand." The transforms are:

- **Default (D145):** full case fold.
- **Canonical (D146):** NFC, then full case fold.
- **Compatibility (D147):** NFKC, then full case fold.
- **Identifier:** `NFKC_Casefold` (the precomputed mapping from
  `DerivedNormalizationProps.txt`), which compatibility-decomposes, case-folds,
  and removes Default_Ignorable_Code_Points.

## Decision

Expose four named comparison functions plus a dispatching `caselessMatch(_:
_: _:)` taking a `CaselessMatching` mode:

- `defaultCaselessMatch` — compare `fullCaseFold(a)` and `fullCaseFold(b)`.
- `canonicalCaselessMatch` — compare `fullCaseFold(NFC(a))` and
  `fullCaseFold(NFC(b))`.
- `compatibilityCaselessMatch` — compare `fullCaseFold(NFKC(a))` and
  `fullCaseFold(NFKC(b))`.
- `identifierCaselessMatch` — compare `nfkcCasefold(a)` and `nfkcCasefold(b)`.

Each is a thin composition of the existing normalization and case-folding APIs,
so it inherits their conformance guarantees.

## Consequences

- Canonical matching differs from default matching exactly when the two
  operands are canonically equal but in different normalization forms (for
  example NFD `e\u{0301}` and NFC `\u{00E9}`): full case fold alone does not
  compose them, so default matching reports them unequal, while canonical
  matching (NFC first) reports them equal. This is the case the roadmap
  requires tests to cover.
- Compatibility matching additionally matches operands that differ only by
  compatibility decompositions (for example superscript two `\u{00B2}` and
  `2`), because the full case fold does not map such code points but NFKC
  decomposes them.
- Identifier matching is the strongest: it also removes Default_Ignorable_Code_
  Points (for example U+034F), so it matches operands the other three modes
  reject.
- Note: the full case fold already decomposes some compatibility characters
  (for example the `ﬁ` ligature U+FB01 maps to `fi`), so a ligature is not a
  valid distinguishing example between default and compatibility matching; the
  tests use superscript two instead.
