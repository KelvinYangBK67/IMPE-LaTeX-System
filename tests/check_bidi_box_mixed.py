"""Check painted glyphs. ActualText preserves the logical bracket in RTL runs."""
from collections import defaultdict
import sys
import unicodedata

import fitz

rows = defaultdict(list)
with fitz.open(sys.argv[1]) as pdf:
    for span in pdf[0].get_texttrace():
        for cp, gid, (x, y), _ in span["chars"]:
            # Shaping may remap an invisible control to a private glyph
            # slot. Inspect painted glyph IDs, including those inside boxes.
            if gid == 0:
                raise AssertionError(f".notdef in {span['font']} at ({x:.1f}, {y:.1f}), U+{cp:04X}")
            if chr(cp).strip():
                rows[round(y, 1)].append((x, (span["font"], gid), chr(cp)))

reference = next(row for row in rows.values()
                 if "".join(c for _, _, c in sorted(row, key=lambda item: item[0])).startswith("Reference"))
brackets = {key: c for _, key, c in reference if c in "()[]"}
assert len(brackets) == 4
lines = ["".join(brackets.get(key, c) for _, key, c in sorted(row, key=lambda item: item[0]))
         for _, row in sorted(rows.items())]
visual_order = "".join(lines)
# Some fonts map a shared Arabic/Persian digit glyph to either scalar.
digits = "".join(str(unicodedata.decimal(c)) if c.isdecimal() else c for c in visual_order)
assert "A12(ABC)באBCBAבא" in digits, ascii(digits)
assert "Marks:" in visual_order
for expected in (
    "Plain:A(בא)B",
    "דג[DEF](ABC)בא",
    "דגABC,DEF67.89בא12,345",
    "דג(ABC[DEF])בא",
    "דג34512בא",
    "Aftertable:ABC",
):
    if expected not in visual_order:
        raise SystemExit(f"Unexpected glyph order for {ascii(expected)}")
print("IMPE-TEST-BIDI-BOX-MIXED-PDF-PASS")
