"""Check the left-to-right coordinates of visible glyphs in the mixed bidi PDF."""
import sys

import fitz

with fitz.open(sys.argv[1]) as pdf:
    page = pdf[0]
    lines = []
    for block in page.get_text("rawdict")["blocks"]:
        for line in block.get("lines", []):
            glyphs = [char for span in line["spans"] for char in span["chars"]]
            lines.append("".join(char["c"] for char in sorted(glyphs, key=lambda char: char["bbox"][0])))

visual_order = "".join("".join(lines).split())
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
