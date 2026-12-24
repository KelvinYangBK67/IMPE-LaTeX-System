"""Run from the checkout with the same TEXINPUTS as run_regressions.ps1."""
import os
from pathlib import Path
import shutil
import subprocess
import sys

import fitz

root = Path(__file__).resolve().parents[1]
out = Path(sys.argv[1]).resolve() / "ying"
out.mkdir(exist_ok=True, parents=True)
native = out / "standalone"
native.mkdir(exist_ok=True)
for component in ("", "inner", "outer", "font", "color"):
    shutil.copy(root / "package" / f"beamer{component}themeYing.sty", native)


def compile_pdf(name, source, engine="lualatex", standalone=False):
    folder = native if standalone else out
    env = os.environ.copy()
    if standalone:
        env.pop("TEXINPUTS", None)
    (folder / f"{name}.tex").write_text(source, encoding="utf8")
    for _ in range(2):
        result = subprocess.run([engine, "-halt-on-error", "-interaction=nonstopmode",
                                 "-recorder", f"{name}.tex"], cwd=folder, env=env,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
        assert not result.returncode, result.stdout[-1600:]
    log = (folder / f"{name}.log").read_text(encoding="utf8", errors="replace")
    for error in ("Overfull", "Missing character:", "undefined references", "Option clash"):
        assert error not in log, (name, error)
    if standalone:
        files = (folder / f"{name}.fls").read_text(encoding="utf8", errors="replace")
        for entry in files.splitlines():
            if entry.startswith("INPUT ") and entry.endswith("Ying.sty"):
                assert (folder / entry[6:]).resolve().parent == folder, entry
        assert "impe.sty" not in files
    if name in ("Madrid", "Berlin"):
        assert f"beamertheme{name}.sty" in log.replace("\n", "") and "themeYing" not in log
    print(name, "compiled", flush=True)
    return fitz.open(folder / f"{name}.pdf")


def color(page, x, y, expected):
    actual = page.get_pixmap().pixel(int(x), int(y))
    assert all(abs(a - b) <= 2 for a, b in zip(actual, bytes.fromhex(expected))), (actual, expected)


def navigation(page, destinations, active=None):
    links = sorted((link["from"].x0, link["from"].x1, link.get("page"))
                   for link in page.get_links() if link["from"].y0 < 6)
    assert [target for _, _, target in links] == destinations, links
    width = page.rect.width / len(links)
    for i, (start, end, _) in enumerate(links):
        assert abs((start + end) / 2 - (i + .5) * width) < 2
        # xdvipdfmx bounds the link by the painted text, not the box.
        assert 0 < end - start < width + 4
        for edge in (i * width + 2, (i + 1) * width - 3):
            color(page, edge, 1, "A9A39E" if active == i else "BFBAB5")


fixture = (root / "tests/ying-navigation.tex").read_text(encoding="utf8")
for engine in ("pdflatex", "xelatex", "lualatex"):
    if not shutil.which(engine):
        print("Unavailable:", engine)
        continue
    with compile_pdf(engine, fixture, engine, True) as pdf:
        assert len(pdf) == 7 and abs(pdf[0].rect.width / pdf[0].rect.height - 4/3) < .001
        for i, active in enumerate((None, 0, 0, 1, 2)):
            navigation(pdf[i], [1, 3, 4], active)
        navigation(pdf[5], [5], 0)
        assert not pdf[6].get_links() and pdf[6].get_text().strip() == "Plain"
        assert "Invisible" not in pdf[1].get_text()
        assert "Second" not in pdf[1].get_text() and "Second" in pdf[2].get_text()
        labels = [span for span in pdf[1].get_texttrace() if span["bbox"][1] < 2 + 5]
        assert labels[0]["size"] > min(s["size"] for s in labels)
        assert "Speaker" in pdf[1].get_text() and "Today" in pdf[1].get_text()

body = r"""
\title{Title}\author{Speaker}\date{Today}
\begin{document}
\section{First}
\begin{frame}{Heading}
\begin{enumerate}\item Body \alert{Alert}\end{enumerate}
\end{frame}
\section{Last}
\begin{frame}{Second}End\end{frame}
\end{document}
"""
wide = r"\documentclass[aspectratio=169]{beamer}" + "\n"
for component in ("color", "outer"):
    source = wide + r"\usetheme{Madrid}\use" + component + "theme{Ying}" + body
    with compile_pdf(component, source, standalone=True) as pdf:
        assert abs(pdf[0].rect.width / pdf[0].rect.height - 16/9) < .001
        if component == "color":
            color(pdf[0], 1, 1, "D5D2CF")
        else:
            assert len([a for a in pdf[0].get_links() if a["from"].y0 < 2]) == 2

with compile_pdf("wide", wide + r"\usetheme{Ying}" + body, standalone=True) as pdf:
    navigation(pdf[0], [0, 1], 0)
    assert abs(pdf[0].rect.width / pdf[0].rect.height - 16/9) < .001

impe = r"\documentclass{impebeamer}" + "\n"
for theme in ("Madrid", "Berlin"):
    # Even a declaration before the full theme must not pull in Ying.
    before = r"\setbeamercolor{alerted text}{fg=blue}" if theme == "Madrid" else ""
    with compile_pdf(theme, impe + before + rf"\usetheme{{{theme}}}" + body) as pdf:
        assert abs(pdf[0].rect.width / pdf[0].rect.height - 16/9) < .001
        assert pdf[0].get_pixmap().pixel(1, 1) != (169, 163, 158)

partial = r"""\documentclass[aspectratio=1610]{impebeamer}
\usecolortheme{seahorse}
\usefonttheme[onlysmall]{structurebold}
\useinnertheme{rectangles}
\setbeamertemplate{blocks}[rounded][shadow=false]
\setbeamercolor*{section in head/foot active}{fg=white,bg=blue}
\setbeamerfont{frametitle}{size=\Large}
\setbeamertemplate{enumerate item}{X}
"""
with compile_pdf("partial", partial + body) as pdf:
    assert abs(pdf[0].rect.width / pdf[0].rect.height - 1.6) < .001
    color(pdf[0], 1, 1, "0000FF")
    color(pdf[0], pdf[0].rect.width - 3, 1, "BFBAB5")
    assert "X" in pdf[0].get_text() and "Speaker" in pdf[0].get_text()

with compile_pdf("split", impe + r"\useoutertheme{split}" + body) as pdf:
    assert "beamerouterthemesplit.sty" in (out / "split.log").read_text(
        encoding="utf8", errors="replace").replace("\n", "")
    assert "themeYing" in (out / "split.log").read_text(encoding="utf8", errors="replace")
    # Split stacks section links vertically in the left half.
    bars = [a["from"] for a in pdf[0].get_links() if a["from"].y0 < 20]
    assert len(bars) == 2 and abs(bars[0].y0 - bars[1].y0) > 3, bars

with compile_pdf("chinese", (root / "tests/ying-default-zh.tex").read_text(encoding="utf8")) as pdf:
    navigation(pdf[1], [1, 2], 0)
    color(pdf[1], 2, 16, "D5D2CF")
    spans = [s for block in pdf[1].get_text("dict")["blocks"]
             for line in block.get("lines", []) for s in line["spans"]]
    for text, size in (("比較", 16), ("起點", 7.5), ("重點", 14.4)):
        assert any(text in s["text"] and abs(s["size"] - size) < .2 for s in spans), text
    assert any("重點" in s["text"] and all(abs(a - b) <= 1 for a, b in
               zip(s["color"].to_bytes(3, "big"), bytes.fromhex("962E26"))) for s in spans)
print("IMPE-TEST-YING-PASS")
