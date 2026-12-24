"""Measure shipped vector marks, not the widths of unbroken TeX input."""
from pathlib import Path
import sys

import fitz

root = Path(sys.argv[1])
doc = fitz.open(root / "text-marks.pdf")
assert len(doc) == 5
page = doc[0]
first = page.get_text("dict")["blocks"][0]["lines"][0]["spans"][0]
em = first["size"]


def near(value, expected):
    assert abs(value - expected) < .035, (value, expected)


def rows(page):
    # All marks on one baseline (including the outer dots) are less
    # than half a cell apart in these fixtures.
    grouped = []
    for path in sorted(page.get_drawings(), key=lambda p: p["rect"].y0):
        if not grouped or path["rect"].y0 - grouped[-1][0]["rect"].y0 > .5 * em:
            grouped.append([])
        grouped[-1].append(path)
    return [sorted(row, key=lambda p: p["rect"].x0) for row in grouped]


def widths(row, *sizes):
    assert len(row) == len(sizes), row
    for p, size in zip(row, sizes):
        near(p["rect"].width, size * em)


def dots(row, count, size=em):
    assert len(row) == count, len(row)
    for dot in row:
        assert dot["type"] == "f" and len(dot["items"]) == 4
        near(dot["rect"].width, .16 * size)
        near(dot["rect"].height, .16 * size)


r = rows(page)
assert len(r) == 22, len(r)
widths(r[0], 3)
near(r[0][0]["rect"].x0, first["origin"][0])
near(r[0][0]["rect"].y0 - first["origin"][1], .25 * em)
near(r[0][0]["width"], .04 * em)
widths(r[1], .94, 1.94)
widths(r[2], .94, .88, .94)
widths(r[3], 2, 2, 1, 1)
widths(r[4], 2, 2)
widths(r[5], 1.94, 1.88, 1.94)
for row in (r[1], r[2], r[5]):
    for a, b in zip(row, row[1:]):
        near(b["rect"].x0 - a["rect"].x1, .12 * em)
for wave in [r[4][1], *r[5]]:
    assert len(wave["items"]) == 16  # four cycles of four quarter arcs
    near(wave["rect"].height, .12 * em)
    near(wave["items"][0][1].y, wave["items"][-1][-1].y)
widths(r[6], 4, 5)
assert len(r[7]) == 8
for group in [r[7][:4], r[7][4:]]:
    line, wave, a, b = sorted(group, key=lambda p: p["rect"].y0)
    assert len(line["items"]) == 1 and len(wave["items"]) == 16
    near(wave["rect"].y0 - line["rect"].y1, .10 * em)
    near(a["rect"].y0 - wave["rect"].y1, .08 * em)
    dots([a, b], 2)
dots(r[8], 5)
dots(r[9], 14)
dots(r[10], 6)
for i, dot in enumerate(r[8]):
    near(dot["rect"].x0, first["origin"][0] + (2*i + .42)*em)
large = r[11][0]["rect"].width / 2
assert large > em
near(r[11][0]["width"], .04 * large)
dots(r[11][1:], 1, large)
for i in range(12, 18):
    widths(r[i], 2)
    assert len(r[i][0]["items"]) == (1 if i < 14 else 16)
widths(r[18], .94, .94)
assert [p["color"] for p in r[18]] == [(1, 0, 0), (0, 0, 1)]
assert len(r[19]) == 2 and r[19][1]["rect"].width > 3*em
widths(r[20], .94, .94)
widths(r[21], 1, 1)
assert "漢武帝外" in page.get_text()

p = doc[1]
g = rows(p)
assert len(g) == 13, len(g)
# The PNG renderer sets optical side kerns of -2% of image width.
cell = fitz.Rect(p.get_image_info()[0]["bbox"]).width * .96 / em
widths(g[0], cell)
widths(g[1], 2 + cell)
widths(g[2], cell - .06, cell - .06)
widths(g[3], 2 + cell)
assert len(g[3][0]["items"]) == 24
dots(g[4], 6)
widths(g[5], 1.2 * cell)
dots(g[6], 1)
dots(g[7], 3)
dots(g[8], 3)
assert len(g[9]) == 2
widths(g[10], .94, cell - .12, .94)
near(g[11][0]["rect"].width, g[12][0]["rect"].width)
assert g[11][0]["rect"].x0 > p.rect.width / 2
assert "𓀀𓐰𓁐" in p.get_text() and "𘬁𖿤𘬂𘬃" in p.get_text()
assert doc.get_toc()[0][1].endswith("孔子與春秋")
assert doc[2].get_links()
assert sum(p["type"] == "f" and len(p["items"]) == 4 for p in doc[2].get_drawings()) == 3

# Stretchable IMPE glue supplies .05em or .15em of the desired gap.
p = doc[3]
j = rows(p)
widths(j[0], .965, 2.015)
widths(j[1], 1, 2.15)
widths(j[2], 3.3)
dots(j[3], 2)
chars = [c for b in p.get_text("rawdict")["blocks"] for line in b.get("lines", [])
         for s in line["spans"] for c in s["chars"]]
for c, dot in zip([c for c in chars if c["c"] in "Wi"][:2], j[3]):
    rect = fitz.Rect(c["bbox"])
    circle = dot["rect"]
    near((circle.x0 + circle.x1)/2, (rect.x0 + rect.x1)/2)
    near((circle.y0 + circle.y1)/2, c["origin"][1] + .28*em)
widths(j[4], 1, 1, 1)
dots(j[5], 2)
images = [fitz.Rect(i["bbox"]) for i in p.get_image_info()]
assert len(images) == 4
for a, b in zip(images[:2], images[2:]):
    near(a.x0, b.x0)
    near(a.width, b.width)
    near(a.height, b.height)
marked = [c for c in chars if c["c"] in "甲乙"][6:14]
assert len(marked) == 8
for a, b in zip(marked[:4], marked[4:]):
    near(a["origin"][0], b["origin"][0])
    near(a["origin"][1] - images[0].y0, b["origin"][1] - images[2].y0)
for segment in (j[-1], rows(doc[4])[0]):
    widths(segment, 2)
    assert len(segment[0]["items"]) == 16

last = rows(doc[4])
widths(last[1], .94, .94)
dots(last[2], 4)
# Both the first inline SVG and the cached form have a single dot.
dots([p for p in doc[4].get_drawings() if p["rect"].y0 > last[2][0]["rect"].y1
      and p["type"] == "f" and len(p["items"]) == 4], 2)

slides = fitz.open(root / "text-marks-beamer.pdf")
assert len(slides) == 2
for i, slide in enumerate(slides):
    near(slide.rect.width / slide.rect.height, 16 / 9)
    marks = [p for p in slide.get_drawings() if p["type"] == "f" and len(p["items"]) == 4]
    assert len(marks) == 5 + 3*i
for name in ("text-marks", "text-marks-beamer"):
    log = (root / (name + ".log")).read_text(encoding="utf8", errors="replace")
    assert "Token not allowed in a PDF string" not in log
print("IMPE-TEST-TEXT-MARKS-PASS")
