"""Compare visible PDF origins with original XSR geometry on the same fonts.

Use the 1.1.5 archive on PYTHONPATH. The fixture has one quadrat or cluster
between two X glyphs on each measured line. Coordinates are normalized to em.
"""
import re
import sys
from pathlib import Path
import fitz
from xsr.font_metrics import load_font
from xsr.egyptian.egyptian_layout import EgyptianLayout
from xsr.egyptian.egyptian_parser import EgyptianParser
from xsr.khitan.khitan_layout import KhitanLayout
from xsr.khitan.khitan_parser import KhitanParser


def font(subdir):
    return load_font(next((Path("assets/fonts") / subdir).glob("Noto*Regular.ttf")))


egypt = EgyptianLayout(font("egyptian"))
khitan = KhitanLayout(font("khitan_small"))
source = Path("tests/outline-comparison.tex").read_text(encoding="utf8")
samples = re.findall(r"^\\Compare(Egypt|Khitan)\{([^}]+)\}", source, re.M)
doc = fitz.open(sys.argv[1])
traces = [(s["font"], s["size"], c) for s in doc[0].get_texttrace() for c in s["chars"]]
markers = [i for i, (name, _, c) in enumerate(traces) if "LibertinusSerif" in name and c[0] == 88]
assert len(markers) == 2 * len(samples)
failed = []
for k, (script, text) in enumerate(samples):
    a, b = markers[2*k:2*k+2]
    _, em, mark = traces[a]
    origin, baseline = mark[3][2], mark[2][1]
    if script == "Egypt":
        box, = egypt.quadrats(EgyptianParser().parse(text))
        ascent = box.height
    else:
        box = khitan.cluster(KhitanParser().parse(text).clusters[0])
        ascent = .5 + box.height / 2
    glyphs = [row for row in traces[a+1:b] if "Noto" in row[0]]
    assert len(glyphs) == len(box.glyphs), (k, glyphs)
    errors = [abs((traces[b][2][2][0]-origin)/em-box.width)]
    for (_, size, c), g in zip(glyphs, box.glyphs):
        scale = getattr(g, "scale", 1.)
        errors.extend([abs(size/em-scale),
                       abs((c[2][0]-origin)/em-(g.x-g.ink_left*scale)),
                       abs((c[2][1]-baseline)/em-(g.y+g.ink_top*scale-ascent))])
    peak = max(errors)
    print(script, k+1, len(glyphs), "max error (em)", round(peak, 5))
    # Insertions use a 160-cell collision grid, including rasterized outlines.
    if peak > (.015 if any(0x13432 <= ord(ch) <= 0x13435 for ch in text) else .002):
        failed.append((k+1, round(peak, 5)))
assert not failed, failed
