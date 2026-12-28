"""Compare painted source glyphs with unbroken runs in the same font."""
import os
from pathlib import Path
import subprocess
import sys

import pymupdf

root = Path(__file__).resolve().parents[1]
out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
# Use exactly the settings and boxes from the manual. The narrow example
# must wrap, including under the public-font substitutions used by CI.
manual = root / "manual/zh"
if (manual / "manual-style.tex").is_file():
    panel = r"\input{manual/zh/manual-style.tex}"
else:
    source = (manual / "impe-manual.tex").read_text(encoding="utf8")
    panel = source[source.index(r"\usepackage{fvextra}"):source.index(r"\newcommand{\IMPEVersionFile}")]
samples = r"""अर्ध जलम् पानी
نِصْفٌ
فِي عَامِ 2026
⁧فِي عَامِ 1,234.56⁩
é ᄒᆞᆫ
\foo{a} $x$ ,,"""
tex = r"""\documentclass[lang=zh]{impeart}
\UseFont{sanskrit,arabic,korean}
""" + panel + r"""
\begin{document}
\pagestyle{empty}
\footnotesize
"""
for mode in ("text", "verb", "verbatim", "wide", "narrow"):
    tex += "\\clearpage\n"
    if mode == "text":
        for line in samples.splitlines()[:-1]:
            tex += "\\noindent\\texttt{" + line + "}\\par\n"
    elif mode == "verb":
        for line in samples.splitlines():
            tex += "\\noindent\\verb|" + line + "|\\par\n"
    elif mode == "verbatim":
        tex += "\\begin{verbatim}\n" + samples + "\n\\end{verbatim}\n"
    else:
        width = "250pt" if mode == "narrow" else r"\linewidth"
        tex += "\\noindent\\begin{minipage}{" + width + "}\n\\begin{ManualPair}\n\\begin{Verbatim}\n"
        tex += "prefix prefix prefix prefix prefix " + samples
        tex += "\n\\end{Verbatim}\n\\ManualOutput\n\\end{ManualPair}\n\\end{minipage}\n"
tex += "\\end{document}\n"
job = out / "source-runs.tex"
job.write_text(tex, encoding="utf8")
env = dict(os.environ, TEXINPUTS=os.pathsep.join([
    (root / "package").as_posix(), root.as_posix(), os.environ.get("TEXINPUTS", "")]))
subprocess.run(["lualatex", "-recorder", "-no-shell-escape", "-interaction=batchmode",
                "-halt-on-error", f"-output-directory={out}", str(job)], cwd=root, env=env, check=True)
files = job.with_suffix(".fls").read_text(errors="replace").replace("\\", "/").lower()
for source in ("package/impeart.cls", "core/lua/impe-router.lua"):
    assert (root / source).as_posix().lower() in files, source
log = job.with_suffix(".log").read_text(errors="replace")
assert "Missing character:" not in log and "Overfull" not in log
with pymupdf.open(job.with_suffix(".pdf")) as doc:
    assert len(doc) == 5
    for i, page in enumerate(doc):
        chars = [(chr(cp), gid, x, y, span["font"]) for span in page.get_texttrace()
                 for cp, gid, (x, y), _ in span["chars"]]
        digits = [font for ch, _, _, _, font in chars if ch.isascii() and ch.isdigit()]
        assert digits and all("LMMono10-Regular" in f for f in digits), (i, digits)
        assert all(gid and ch != "◌" for ch, gid, *_ in chars)
        # Compare the shaped faces and glyphs, then check relative mark
        # placement within the Arabic word against ordinary text.
        shapes = []
        for lo, hi in [(0x900, 0x97f), (0x600, 0x6ff), (0x1100, 0x11ff)]:
            run = [(gid, x, y, font) for ch, gid, x, y, font in chars if lo <= ord(ch) <= hi]
            assert run, (i, lo)
            shapes.append([(g, f) for g, x, y, f in run])
        anchor = next(y for ch, _, _, y, _ in chars if ch == "ص")
        word = [(gid, x, y) for ch, gid, x, y, _ in chars if abs(y-anchor) < 4]
        offsets = [(gid, x-word[0][1], y-anchor) for gid, x, y in word]
        accent = [(ch, gid) for ch, gid, *_ in chars if ch in "eé́"]
        if i == 0:
            ref_offsets = offsets
            ref_accent = accent
            assert accent
            reference = shapes
        else:
            assert shapes == reference, (i, shapes, reference)
            assert len(offsets) == len(ref_offsets)
            for (g, x, y), (rg, rx, ry) in zip(offsets, ref_offsets):
                assert g == rg and abs(x-rx) < .05 and abs(y-ry) < .05, (i, offsets)
            assert accent[-len(ref_accent):] == ref_accent, (i, accent)
        for marker, expected in [("0", "2026"), ("1", "1,234.56")]:
            baseline = next(y for c, g, x, y, f in chars if c == marker)
            row = sorted((x, c) for c, g, x, y, f in chars
                         if abs(y-baseline) < 1 and c in "0123456789,.")
            assert "".join(c for _, c in row) == expected, (i, row)
        if i:
            literal = "".join(c for c, *_ in chars if c.isascii() and not c.isspace())
            assert r"\foo{a}$x$,," in literal, (i, literal)
        if i >= 3:
            lines = {round(y) for c, g, x, y, f in chars if c == "p"}
            assert (len(lines) > 1) == (i == 4), (i, lines)
    print("IMPE-VERBATIM-SHAPING-PASS", job)
