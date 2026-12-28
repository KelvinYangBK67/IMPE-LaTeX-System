"""Check painted glyph positions, not the PDF reader's bidi reconstruction."""
from pathlib import Path
import sys
import unicodedata

import fitz

root = Path(sys.argv[1])
pt = 72 / 72.27


def rows(page):
    glyphs = []
    for span in page.get_texttrace():
        for cp, gid, (x, y), box in span["chars"]:
            assert gid != 0, (span["font"], x, y)
            if chr(cp).strip():
                glyphs.append((y, x, box[2], (span["font"], gid), chr(cp)))
    lines = []
    for y, x, end, key, char in sorted(glyphs):
        # Vowel signs may be offset vertically from their bases.
        if not lines or y - top > 11:
            top = y
            lines.append([])
        lines[-1].append((x, end, key, y, char))
    return [sorted(line) for line in lines]


def visual(line, mirrors=None):
    text = "".join((mirrors or {}).get(key, char) for _, _, key, _, char in line)
    return unicodedata.normalize("NFKC", text)


def close(x, y):
    assert abs(x - y) < .15, (x, y)


def columns(page, lines):
    rules = [d["rect"] for d in page.get_drawings()]
    assert len(rules) == 3
    for i, rule in enumerate(rules):
        close(rule.width, 70 * pt)
        close(rule.x0, rules[0].x0 + i * 82 * pt)
        cell = [g for g in lines[0] if rule.x0 - .1 <= g[0] < rule.x1]
        assert visual(cell) == ".םולש", visual(cell)
        left = cell[0][0] - rule.x0
        right = rule.x1 - cell[-1][1]
        close([left, left - right, right][i], 0)
    assert [visual(line) for line in lines[1:3]] == ["A2026B", "123!"]


with fitz.open(root / "bidi-table-native.pdf") as doc:
    page = doc[0]
    lines = rows(page)
    columns(page, lines[1:4])
    # Paragraph, tabular*, multicolumn, nested table, explicit directions,
    # hbox, mbox, parbox, raw alignment, following paragraph.
    assert visual(lines[0]) == ".םולש"
    rest = [visual(line) for line in lines[4:]]
    assert rest == [
        "West!םולש", ".םלועםולש", ".םולשZ!םולש", "םולש..םולש.םולש",
        "םולש.", ".םולש", "םולש.", "םולש.", ".םולש", "םולש.", "Done.",
    ], rest
    close(lines[4][-1][1] - lines[4][0][0], 260 * pt)

with fitz.open(root / "bidi-table.pdf") as doc:
    assert len(doc) == 2
    page = doc[1]
    lines = rows(page)
    columns(page, lines[:3])
    rest = [visual(line) for line in lines[3:]]
    assert rest[:5] == ["West.םולש!םולש?םולש", ".םולש!םולש?םולש", ".םולש",
                        "West.םולש", ".םולשZ!םולש"], rest
    assert rest[5].startswith("Done.")
    assert rest[6:] == ["abefi=j", "cdghk=l", "x=y", "z=1"], rest
    # The same printed bracket may have multiple logical code points.
    mirrors = {g[2]: c for g, c in zip(lines[8][-4:], "()[]")}
    page = doc[0]
    rules = [d["rect"] for d in page.get_drawings()]
    assert len(rules) == 3
    for rule in rules:
        close(rule.width, 324 * pt)
    lines = rows(page)
    assert len(lines) == 25 and visual(lines[0]) == "普通欄段落欄"
    middle = rules[0].x0 + 162 * pt
    actual = []
    for i, line in enumerate(lines[1:]):
        # The paragraph column is an independent reference for the full
        # shaped run, including mark offsets, numeric runs and isolates.
        cell = [g for g in line if g[0] < middle]
        ref = [g for g in line if g[0] >= middle]
        assert len(cell) == len(ref) > 0, i
        for a, b in zip(cell, ref):
            assert a[2] == b[2], (i, a, b)
            close(a[0] - cell[0][0], b[0] - ref[0][0])
            close(a[3], b[3])
        actual.append(visual(cell, mirrors))
    assert "".join(s[0] for s in actual[:11]) == "...!!.؟!.!?", actual
    assert actual[14].startswith("!") and actual[14].endswith("2026")
    assert actual[15] == ":בא(םולש)"
    assert actual[17].startswith(".1,234.5612.52026")
    digits = "".join(str(unicodedata.decimal(c)) if c.isdecimal() else c for c in actual[18])
    assert digits.startswith(".1٬234٫56"), digits
    assert actual[19:] == [".דג(ABC[DEF])בא", ".םולשABC", "םולשEnglish.",
                           ".םולשEnglish", ".םולשAבאB"], actual

with fitz.open(root / "bidi-table-beamer.pdf") as doc:
    assert visual(rows(doc[0])[0]) == "West.םולשRight"
print("IMPE-TEST-BIDI-TABLE-PDF-PASS")
