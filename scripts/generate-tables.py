#!/usr/bin/env python3
"""Generate Swift tables from vendored Unicode 18.0.0 UCD.

Inputs (in Tests/Conformance): UnicodeData.txt, DerivedNormalizationProps.txt,
CompositionExclusions.txt, CaseFolding.txt.
Output: Sources/UnicodeNormalization/GeneratedTables.swift (committed; regenerated
by scripts/check.sh and must be byte-identical).
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
UCD = ROOT / "Tests" / "Conformance"

def parse_ranges(text):
    for line in text.splitlines():
        line = line.split("#")[0].strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split(";")]
        rng = parts[0].strip()
        if ".." in rng:
            a, b = rng.split("..")
            yield int(a, 16), int(b, 16), parts[1:]
        else:
            yield int(rng, 16), int(rng, 16), parts[1:]

def _ranges_from_sorted(values):
    out = []
    start = prev = values[0]
    for v in values[1:]:
        if v == prev + 1:
            prev = v
        else:
            out.append((start, prev))
            start = prev = v
    out.append((start, prev))
    return out

def parse_unicode_data():
    import re
    ccc = {}
    decomp = {}
    compat = set()
    for a, b, parts in parse_ranges((UCD / "UnicodeData.txt").read_text()):
        # parts after splitting on ";": [name, gc, ccc, bidir-class, decomp, ...]
        ccc_s = parts[2].strip() if len(parts) > 2 else ""
        decomp_s = parts[4].strip() if len(parts) > 4 else ""
        ccc_v = int(ccc_s) if ccc_s else 0
        for cp in range(a, b + 1):
            ccc[cp] = ccc_v
            if decomp_s:
                m = re.match(r"^(<[a-zA-Z]+>)\s*(.*)$", decomp_s)
                if m:
                    is_compat = True
                    rest = m.group(2).strip()
                else:
                    is_compat = False
                    rest = decomp_s
                tokens = rest.split()
                try:
                    decomp[cp] = [int(h, 16) for h in tokens]
                    if is_compat:
                        compat.add(cp)
                except ValueError:
                    pass  # special compression form; leave out
    return ccc, decomp, compat

def parse_qc():
    qc = {"NFC_QC": {}, "NFD_QC": {}, "NFKC_QC": {}, "NFKD_QC": {}}
    for a, b, parts in parse_ranges((UCD / "DerivedNormalizationProps.txt").read_text()):
        prop = parts[0].strip()
        val = parts[1].strip() if len(parts) > 1 else ""
        if prop in qc and val:
            for cp in range(a, b + 1):
                qc[prop][cp] = val
    return qc

def parse_exclusions():
    excl = set()
    text = (UCD / "DerivedNormalizationProps.txt").read_text()
    start = text.index("# Derived Property: Full_Composition_Exclusion")
    end = text.index("# Total code points", start)
    for a, b, parts in parse_ranges(text[start:end]):
        for cp in range(a, b + 1):
            excl.add(cp)
    return excl

def parse_case_folding():
    full = {}
    simple = {}
    for line in (UCD / "CaseFolding.txt").read_text().splitlines():
        line = line.split("#")[0].strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split(";")]
        cp = int(parts[0].strip(), 16)
        status = parts[1].strip().split()[0] if len(parts) > 1 else ""
        mapping = parts[2].strip() if len(parts) > 2 else ""
        full_list = [int(h, 16) for h in mapping.split()]
        if status == "C":
            full[cp] = full_list
            simple[cp] = full_list
        elif status == "F":
            full[cp] = full_list
            # simple mapping for F-status chars is implicit (unchanged); we omit
        elif status == "S":
            simple[cp] = full_list
            # S-only chars (no F line) have no full folding; full = unchanged (omit)
        elif status == "T":
            # Turkish variant; handled separately in code, not in default folding
            pass
    return full, simple


def parse_turkic_folding():
    turkic = {}
    for line in (UCD / "CaseFolding.txt").read_text().splitlines():
        line = line.split("#")[0].strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split(";")]
        cp = int(parts[0].strip(), 16)
        status = parts[1].strip().split()[0] if len(parts) > 1 else ""
        mapping = parts[2].strip() if len(parts) > 2 else ""
        if status != "T":
            continue
        turkic[cp] = [int(h, 16) for h in mapping.split()]
    return turkic

def parse_nfkc_casefold():
    text = (UCD / "DerivedNormalizationProps.txt").read_text()
    start = text.index("# Derived Property:   NFKC_Casefold")
    end = text.index("# Derived Property:", start + 1)
    out = {}
    for line in text[start:end].splitlines():
        line = line.split("#")[0].strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split(";")]
        rng = parts[0].strip()
        mapping = parts[2].strip() if len(parts) > 2 else ""
        if ".." in rng:
            a, b = rng.split("..")
            lo, hi = int(a, 16), int(b, 16)
        else:
            lo = hi = int(rng, 16)
        m = [int(h, 16) for h in mapping.split()] if mapping else []
        for cp in range(lo, hi + 1):
            out[cp] = m
    return out

def write_file(name, body):
    target = ROOT / "Sources" / "UnicodeNormalization" / name
    target.write_text(
        "// Generated by scripts/generate-tables.py from the Unicode 18.0.0 UCD. DO NOT EDIT.\n"
        "import Foundation\n\n"
        "extension UnicodeNormalizationData {\n" + body + "\n}\n"
    )
    print(f"wrote {target} ({target.stat().st_size} bytes)")

def main():
    ccc, decomp, compat = parse_unicode_data()
    qc = parse_qc()
    excl = parse_exclusions()
    fold_full, fold_simple = parse_case_folding()
    turkic = parse_turkic_folding()
    nfkc_cf = parse_nfkc_casefold()

    by_ccc = {}
    for cp, v in ccc.items():
        by_ccc.setdefault(v, set()).add(cp)

    ccc_lines = []
    for v in sorted(by_ccc):
        for a, b in _ranges_from_sorted(sorted(by_ccc[v])):
            ccc_lines.append(f"        CCCEntry(start: 0x{a:04X}, end: 0x{b:04X}, value: {v}),")

    comp_decomp = {cp: m for cp, m in decomp.items() if cp not in compat}
    compat_decomp = {cp: m for cp, m in decomp.items() if cp in compat}

    # Composition: invert 2-codepoint canonical mappings (Hangul handled algorithmically).
    composition = {}
    for cp, m in comp_decomp.items():
        if len(m) != 2:
            continue
        composition[(m[0], m[1])] = cp

    def decomp_block(name, table):
        if not table:
            return f"    static let {name}: [UInt32: [UInt32]] = [:]"
        lines = [f"    static let {name}: [UInt32: [UInt32]] = ["]
        for cp in sorted(table):
            m = ", ".join(f"0x{h:04X}" for h in table[cp])
            lines.append(f"        0x{cp:04X}: [{m}],")
        lines.append("    ]")
        return "\n".join(lines)

    def qc_block(name, d):
        lines = [f"    static let {name}: [UInt32: UInt8] = ["]
        for cp in sorted(d):
            tag = {"Yes": 1, "No": 2, "N": 2, "M": 3, "Maybe": 3}[d[cp]]
            lines.append(f"        0x{cp:04X}: {tag},")
        lines.append("    ]")
        return "\n".join(lines)

    excl_lines = "\n".join(f"        0x{cp:04X}," for cp in sorted(excl))

    def fold_block(name, table):
        lines = [f"    static let {name}: [UInt32: [UInt32]] = ["]
        for cp in sorted(table):
            m = ", ".join(f"0x{h:04X}" for h in table[cp])
            lines.append(f"        0x{cp:04X}: [{m}],")
        lines.append("    ]")
        return "\n".join(lines)

    main_target = ROOT / "Sources" / "UnicodeNormalization" / "GeneratedTables.swift"
    if main_target.exists():
        main_target.unlink()

    header = (
        "// Generated by scripts/generate-tables.py from the Unicode 18.0.0 UCD. DO NOT EDIT.\n"
        "import Foundation\n\n"
        "struct CCCEntry {\n"
        "    let start: UInt32\n"
        "    let end: UInt32\n"
        "    let value: UInt8\n"
        "}\n\n"
        "enum UnicodeNormalizationData {}\n"
    )
    header_target = ROOT / "Sources" / "UnicodeNormalization" / "GeneratedTables.swift"
    header_target.write_text(header)
    print(f"wrote {header_target} ({header_target.stat().st_size} bytes)")

    write_file("GeneratedCCC.swift", "    static let canonicalCombiningClassRanges: [CCCEntry] = [\n" + "\n".join(ccc_lines) + "\n    ]")
    write_file("GeneratedDecomposition.swift", decomp_block("canonicalDecomposition", comp_decomp) + "\n\n" + decomp_block("compatibilityDecomposition", compat_decomp))

    comp_lines = ["    static let compositionTable: [UInt64: UInt32] = ["]
    for (s_, c_), cp in sorted(composition.items(), key=lambda kv: (kv[0][0], kv[0][1])):
        key = (s_ << 32) | c_
        comp_lines.append(f"        0x{key:016X}: 0x{cp:04X},")
    comp_lines.append("    ]")
    write_file("GeneratedComposition.swift", "\n".join(comp_lines))
    write_file("GeneratedExclusions.swift", "    static let compositionExclusions: Set<UInt32> = [\n" + excl_lines + "\n    ]")
    def qc_ranges(d):
        keys = sorted(d)
        if not keys: return []
        ranges = []
        a = b = keys[0]; v = d[keys[0]]
        for cp in keys[1:]:
            if cp == b + 1 and d[cp] == v:
                b = cp
            else:
                ranges.append((a, b, v)); a = b = cp; v = d[cp]
        ranges.append((a, b, v))
        return ranges

    def qc_range_block(name, d):
        lines = [f"    static let {name}: [(UInt32, UInt32, UInt8)] = ["]
        for a, b, v in qc_ranges(d):
            tag = {"Yes": 1, "No": 2, "N": 2, "M": 3, "Maybe": 3}[d[a]]
            lines.append(f"        (0x{a:04X}, 0x{b:04X}, {tag}),")
        lines.append("    ]")
        return "\n".join(lines)

    for fname, label in [("nfcQC", "NFC_QC"), ("nfdQC", "NFD_QC"), ("nfkcQC", "NFKC_QC"), ("nfkdQC", "NFKD_QC")]:
        write_file(f"GeneratedQC_{fname}.swift", qc_range_block(fname, qc[label]))

    # Case folding (full default, simple default, Turkic variant, NFKC_Casefold)
    write_file("GeneratedCaseFolding.swift",
               fold_block("fullCaseFolding", fold_full) + "\n\n" +
               fold_block("simpleCaseFolding", fold_simple) + "\n\n" +
               fold_block("turkicCaseFolding", turkic))

    def nfkc_block(name, table):
        lines = [f"    static let {name}: [UInt32: [UInt32]] = ["]
        for cp in sorted(table):
            m = ", ".join(f"0x{h:04X}" for h in table[cp])
            lines.append(f"        0x{cp:04X}: [{m}],")
        lines.append("    ]")
        return "\n".join(lines)

    write_file("GeneratedNFKC_Casefold.swift", nfkc_block("nfkcCasefold", nfkc_cf))

if __name__ == "__main__":
    main()
