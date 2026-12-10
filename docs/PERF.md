# Performance

Benchmark: normalize 10 MB of mixed-script text to each form, and quick-check it.
Run with `scripts/check.sh --quick` (builds the `Bench` executable in release mode
and runs it). The `Bench` target also verifies the quick-check fast path: pure
ASCII text must return `true` without a full normalization.

## Environment

- CPU: Apple M6
- OS: macOS 27.2.1
- Swift: 6.4.2 (release build, `-c release`)

## Corpus

10 MB (10,485,770 bytes, 6,440,882 scalars) of mixed-script text: Latin, Greek,
Cyrillic, CJK, Arabic, plus precomposed characters (`café`, `naïve`, `ß`),
decomposed sequences (`e\u{0301}`), compatibility characters (`²`, `ﬁ`), and
Hangul. The corpus is deliberately **not** in any single normalized form, so the
normalization work is real and the quick-checks exercise both the NO early-exit
and the MAYBE fall-through paths.

## Results

Times are wall-clock for the whole 10 MB corpus; throughput is MB/s over the
corpus byte count.

| Operation | Time (s) | Throughput (MB/s) |
| --- | --- | --- |
| NFC | 0.793 | 12.6 |
| NFD | 0.584 | 17.1 |
| NFKC | 0.802 | 12.5 |
| NFKD | 0.594 | 16.8 |
| NFC quick-check | 1.030 | 9.7 |
| NFD quick-check | ~0.000 | (early exit) |
| NFKC quick-check | ~0.000 | (early exit) |
| NFKD quick-check | ~0.000 | (early exit) |

### Reading the quick-check numbers

- **NFC quick-check (1.030 s):** the corpus is not NFC (it contains decomposed
  sequences), so the scan finds MAYBE scalars and falls through to a full
  normalization plus a scalar-by-scalar comparison. It is therefore slower than
  `normalize` alone, which is expected: the quick-check only pays the full cost
  when the text is not already in the form.
- **NFD / NFKC / NFKD quick-check (~0.000 s):** the corpus contains precomposed
  characters (e.g. `é`), which are a NO tag for the decomposed forms. The scan
  returns `false` on the first such scalar, so the call exits almost immediately.
  This is the NO early-exit path, not a full normalization.

### Fast path (pure ASCII text)

Pure ASCII text (every scalar below 0x80) takes the fast path: `isNormalized`
returns `true` after a single scan, with no full normalization. This is sound
because ASCII has no decompositions, no combining marks, and no composition
opportunities.

Note: the quick check's "all-YES" is **not** a sound fast path. A string can
have all-YES scalars and still need canonical reordering or composition (e.g.
`036E 0319`, a CCC violation). Only the NO early-exit (any NO tag → definitely
not normalized) and the pure-ASCII shortcut are sound.

| Operation | Time (s) | Throughput (MB/s) |
| --- | --- | --- |
| `isNormalized` fast path (pure ASCII, ~10 MB) | 0.860 | 32.7 |

The fast path is also covered by unit tests: `testFastPathIsTakenForPureASCIIText`
asserts via a test seam that the fast path is taken for pure ASCII text, and
`testFastPathNotTakenForAllYESNonASCIIText` asserts it is **not** taken for
non-ASCII all-YES text (the CCC violation case).
