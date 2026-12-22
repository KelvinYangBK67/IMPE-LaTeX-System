"""Verify actual native CJK punctuation glyphs and balanced direction nodes."""
from collections import Counter
from pathlib import Path
import sys

import fitz


path = Path(sys.argv[1])
punctuation = "／，。（）"
with fitz.open(path) as pdf:
    glyphs = Counter(
        char
        for page in pdf
        for block in page.get_text("dict")["blocks"]
        for line in block.get("lines", [])
        for span in line["spans"]
        if "IMPEFixture1" in span["font"]
        for char in span["text"]
        if char in punctuation
    )

if any(glyphs[char] != 3 for char in punctuation):
    raise SystemExit(f"Expected each punctuation glyph in IMPEFixture1 three times: {ascii(glyphs)}")

log = path.with_suffix(".log").read_text(encoding="utf-8", errors="replace")
if r"\endL or \endR problem" in log:
    raise SystemExit("Unbalanced direction nodes")
print("IMPE-TEST-NATIVE-PUNCTUATION-PDF-PASS")
