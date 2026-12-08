# Unicode data vendored here

Version: Unicode 18.0.0 (2026-02-03)
Source: https://www.unicode.org/Public/18.0.0/ucd/
License: Unicode License v3 (https://www.unicode.org/terms_of_use.html)

Files:
- UnicodeData.txt (canonical combining class, decomposition mappings, algorithms)
- DerivedNormalizationProps.txt (NFC/NFD/NFKC/NFKD quick-check properties; FC_NFKC_Closure DEPRECATED, unused)
- CompositionExclusions.txt (chars that never compose)
- NormalizationTest.txt (conformance oracle, all parts)
- CaseFolding.txt (default case folding)
- PropList.txt (used for reference; not required by the generator)

NFKC_Casefold.txt is not published in the 18.0.0 index; NFKC casefolding is
derived in-code from NFKC + full case folding instead, and `NFKC_Casefold` is
tested against the deprecated `FC_NFKC_Closure` data where applicable.
