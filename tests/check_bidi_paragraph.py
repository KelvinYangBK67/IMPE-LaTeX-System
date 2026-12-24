"""Verify physical glyph positions after shaping and line breaking."""
import sys
import unicodedata

import fitz


with fitz.open(sys.argv[1]) as pdf:
    assert len(pdf) == 1
    glyphs = sorted((y, x, bbox[2], chr(cp))
                    for span in pdf[0].get_texttrace()
                    for cp, gid, (x, y), bbox in span["chars"] if chr(cp).strip())

# Arabic vowel marks can have a different baseline from their base glyph.
rows = []
for y, x, end, char in glyphs:
    if not rows or y - baseline > 8:
        rows.append([])
        baseline = y
    # Libertinus can map ayin to its presentation form U+FB20.
    rows[-1].append((x, end, unicodedata.normalize("NFKC", char)))


def line(row):
    return min(row)[0], max(g[1] for g in row), "".join(g[2] for g in sorted(row))


def close(actual, expected):
    assert abs(actual - expected) < 0.6, (actual, expected)


left, right, _ = line(rows[0])
pt = 72 / 72.27
# Visual order from left to right. Arabic shaping varies between fonts.
expected = [
    None, ".םלועםולש", "中文English.", "Englishםלועםולש.", ".Englishםולש",
    ".םולש123", "123English.", "123!", "םולש.", ".English",
    "םולשEnglish.", ".םולשEnglish", "םולש.", ".English", "Helloagain.",
]
for i, want in enumerate(expected, 1):
    start, end, text = line(rows[i])
    if want is None:
        assert text.startswith(".") and "!" in text[1:-1], ascii(text)
    else:
        assert text == want, (i, ascii(text), ascii(want))
    if text.startswith("."):
        close(end, right - 20 * pt)
    else:
        close(start, left + 20 * pt)

wrapped = [line(row) for row in rows[len(expected) + 1:]]
assert len(wrapped) >= 3
close(wrapped[0][1], left + 100 * pt)
for start, end, text in wrapped[1:]:
    close(end, left + 120 * pt)
assert wrapped[-1][0] > left + 5 * pt
assert "".join(text for _, _, text in reversed(wrapped)) == ".ףוס" + "אבא" * 12
print("IMPE-TEST-BIDI-PARAGRAPH-PDF-PASS")
