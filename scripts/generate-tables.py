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
        parts = line.split(";")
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
    for a, b, parts in parse_ranges((UCD / "CompositionExclusions.txt").read_text()):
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
        parts = line.split(";")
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
            if cp not in full:
                full[cp] = full_list
        elif status == "T":
            # Turkish variant; handled separately in code, not in default folding
            pass
    return full, simple

def main():
    ccc, decomp, compat = parse_unicode_data()
    qc = parse_qc()
    excl = parse_exclusions()
    fold_full, fold_simple = parse_case_folding()

    by_ccc = {}
    for cp, v in ccc.items():
        by_ccc.setdefault(v, set()).add(cp)

    ccc_lines = []
    for v in sorted(by_ccc):
        for a, b in _ranges_from_sorted(sorted(by_ccc[v])):
            ccc_lines.append(f"        CCCEntry(start: 0x{a:04X}, end: 0x{b:04X}, value: {v}),")

    comp_decomp = {cp: m for cp, m in decomp.items() if cp not in compat}
    compat_decomp = {cp: m for cp, m in decomp.items() if cp in compat}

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

    out = f"""// Generated by scripts/generate-tables.py from the Unicode 18.0.0 UCD. DO NOT EDIT.
// Sources: https://www.unicode.org/Public/18.0.0/ucd/ (Unicode License v3)
import Foundation

struct CCCEntry {{
    let start: UInt32
    let end: UInt32
    let value: UInt8
}}

enum UnicodeNormalizationData {{
    static let canonicalCombiningClassRanges: [CCCEntry] = [
{chr(10).join(ccc_lines)}
    ]

{decomp_block("canonicalDecomposition", comp_decomp)}

{decomp_block("compatibilityDecomposition", compat_decomp)}

{qc_block("nfcQC", qc["NFC_QC"])}

{qc_block("nfdQC", qc["NFD_QC"])}

{qc_block("nfkcQC", qc["NFKC_QC"])}

{qc_block("nfkdQC", qc["NFKD_QC"])}

    static let compositionExclusions: Set<UInt32> = [
{excl_lines}
    ]

{fold_block("fullCaseFolding", fold_full)}

{fold_block("simpleCaseFolding", fold_simple)}
}}
"""
    target = ROOT / "Sources" / "UnicodeNormalization" / "GeneratedTables.swift"
    target.write_text(out)
    print(f"wrote {target} ({len(out)} bytes)")

if __name__ == "__main__":
    main()
