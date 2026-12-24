"""Check PDF advances, ink, extraction and line breaks after HarfBuzz shaping."""
from pathlib import Path
import sys

import fitz


def ink(page, left, baseline, em):
    # Rasterize two cells at a fixed resolution relative to the body size.
    scale = 120 / em
    rect = fitz.Rect(left, baseline - .8 * em, left + 2 * em, baseline + .1 * em)
    pix = page.get_pixmap(matrix=fitz.Matrix(scale, scale), clip=rect, colorspace=fitz.csGRAY)
    data = pix.samples
    points = [(i % pix.width, i // pix.width) for i, v in enumerate(data) if v < 128]
    assert points
    columns = sorted({x for x, _ in points})
    runs = 1 + sum(b > a + 1 for a, b in zip(columns, columns[1:]))
    ys = [y for _, y in points]
    center = (baseline * scale - pix.y - (min(ys) + max(ys)) / 2) / 120
    return runs, center, columns[-1] - columns[0]


def check_row(page, span, expected):
    em = span["size"]
    assert span["font"].startswith(expected), (span["font"], expected)
    chars = span["chars"]
    assert all(gid != 0 for _, gid, _, _ in chars)
    han = [(x, y) for cp, _, (x, y), _ in chars if cp == ord("漢")]
    assert len(han) == 3, han
    (x, y), (middle, _), (end, _) = han
    for advance in (middle - x, end - middle):
        assert abs(advance - 3 * em) < .03, (span["font"], advance, em)
    dash = ink(page, x + em, y, em)
    dots = ink(page, middle + em, y, em)
    assert dash[0] == 1 and dash[2] > 1.7 * 120, dash
    assert dots[0] == 6 and dots[2] > 1.5 * 120, dots
    assert .30 < dots[1] < .46 and abs(dash[1] - dots[1]) < .06, (dash, dots)


root = Path(sys.argv[1])
regular = "ShangguSerif-Regular"
faces = [regular, "ShangguSerif-Bold", "LXGWWenKaiTC-Regular", regular, regular]
if "--public" in sys.argv:
    # CI substitutes one real CJK font for the local catalog faces.
    faces = [("NotoSerifCJK", "ShangguSerif")] * len(faces)
else:
    faces += ["NotoSerifSC-Regular", "NotoSerifTC-Regular", "NotoSerifSC-Bold", "NotoSerifTC-Regular"]

# Beamer may use either family, according to its theme.
slides = [("ShangguSerif-" + style, "ShangguSans-" + style, "NotoSerifCJK")
          for style in ("Regular", "Bold")]
for name, expected in (("cjk-punctuation", faces), ("cjk-punctuation-beamer", slides)):
    with fitz.open(root / (name + ".pdf")) as pdf:
        assert len(pdf) == 1
        page = pdf[0]
        lines = page.get_text().splitlines()
        count = len(expected)
        assert lines[:count] == ["漢——漢……漢"] * count, lines
        spans = page.get_texttrace()
        for i, face in enumerate(expected):
            check_row(page, spans[i], face)
        if name == "cjk-punctuation":
            assert spans[3]["size"] > spans[0]["size"] > spans[4]["size"]
            western_y = spans[count]["chars"][0][2][1]
            for span in spans[count:]:
                if abs(span["chars"][0][2][1] - western_y) < .1:
                    assert span["font"].startswith("LibertinusSerif"), span["font"]
            assert any(s["font"].startswith("LibertinusSerif") and
                       "".join(chr(c[0]) for c in s["chars"]) == "A—B…C" for s in spans)
            assert lines[count] == "A—B–C…D “English” ‘test’ Straße–Weg"
            # PDF readers may infer spaces from normal inter-script glue.
            assert lines[count + 1].replace(" ", "") == "中文A—B…C中文"
            assert lines[count + 2:] == [
                "漢—漢…漢⸺漢──漢",
                "「——」（……）？！志！！志～～志『書』“書”‘語’",
                "天地人", "——春秋", "冬", "天地人", "……春秋", "冬",
                "天地人——", "春秋冬", "天地人……", "春秋冬",
                "天地人", "「——」", "春秋冬", "天地人", "（……）", "春秋冬",
            ], lines[count:]
print("IMPE-TEST-CJK-PUNCTUATION-PASS")
