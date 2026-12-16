"""Compare grammar, slots and placement using shared synthetic metrics."""
import itertools
from pathlib import Path
import subprocess
import tempfile

from xsr.errors import XSRError
from xsr.font_metrics import GlyphMetrics
from xsr.khitan.khitan_parser import KhitanParser
from xsr.khitan.khitan_layout import KhitanLayout, slots


class TestFont:
    def glyph(self, cp):
        w = (800 + cp % 3 * 200) / 1000
        return GlyphMetrics(w, (0, -.125, w, .75 + cp % 2 * .25))


layout = KhitanLayout(TestFont())
parser = KhitanParser()


def reference(text):
    try:
        run = parser.parse(text)
    except XSRError:
        return "invalid"
    result = []
    for cluster, sep in itertools.zip_longest(run.clusters, run.separators):
        b = layout.cluster(cluster)
        result.extend([cluster.kind, f"{b.width:.5f},{b.height:.5f}"])
        for (row, col), g in zip(slots(cluster), b.glyphs, strict=True):
            result.append(f"{row},{col},{g.x:.5f},{g.y:.5f}")
        result.append({"space": "32", "zwsp": "8203", None: "0"}[sep])
    return " ".join(result)


alphabet = "".join(map(chr, [0x18B00, 0x18B01, 0x18CFF, 0x16FE4, 32, 8203, 65]))
cases = ["".join(t) for n in range(5) for t in itertools.product(alphabet, repeat=n)]
cases.extend(alphabet[0] + filler + alphabet[1] * n
             for n in range(4, 65) for filler in ("", alphabet[3]))
with tempfile.TemporaryDirectory() as folder:
    path = Path(folder, "input.txt")
    path.write_text("\n".join(cases), encoding="utf8", newline="\n")
    actual = subprocess.check_output(["texlua", "tests/diff_khitan.lua", path]).decode().splitlines()
    for case, got in zip(cases, actual, strict=True):
        expected = reference(case)
        assert expected == got, (case, expected, got)
print(len(cases), "Khitan comparisons passed")
