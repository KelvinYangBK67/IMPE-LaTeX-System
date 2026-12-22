"""Focused book and font probes. Run from the checkout with the XSR fixtures."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import os
import re
import subprocess
import sys
import tempfile
import traceback

import pymupdf

from prepare_cjk import fixtures, prepare

root = Path.cwd()
build = root / "tests/build"
build.mkdir(exist_ok=True)
out = Path(tempfile.mkdtemp(dir=build, prefix="candidate-"))
print(out)
(out / "impe.local.tex").write_text(
    r"\SetCatalogFontRoot{" + (root / "assets/fonts").as_posix() + "}\n", encoding="utf8")
env = dict(os.environ, TEXINPUTS=os.pathsep.join(
    [(root / d).as_posix() for d in (out, "package", ".")] + [""]))

prepare()
for face in fixtures.glob("IMPEFixture*.otf"):
    (out / face.name).write_bytes(face.read_bytes())

cases = {
    "book": r"""\documentclass{impebook}
\UseFeature{hyperlinks}
\title{A Long History of Writing and Printing across Languages and Cultures}
\subtitle{Collected Essays}
\author{Alice\thanks{Support note}\and Bob}\date{December}
\begin{document}
\frontmatter\maketitle
\tableofcontents
\chapter{Preface}Intro
\mainmatter\chapter{Study}Body
\newpage Running
\backmatter\chapter{Afterword}End
""",
    "zh": r"""\documentclass[lang=zh]{impebook}
\UseWriting{[file=IMPEFixture1.otf]chinese}
\title{文字學}\date{}
\begin{document}\maketitle
\noindent Inner \thepage
""",
    "subtitle": r"""\documentclass[12pt]{impeart}
\UseTemplateSet{features={hyperlinks}}
\UseSubtitleStyle{dash}
\title{Title\\Line}\subtitle{Subtitle}\author{}\date{}
\begin{document}\maketitle
""",
    "theme": r"""\documentclass{impebeamer}
\UseSubtitleStyle{dash}
\usetheme{Boadilla}
\setbeamerfont{title}{size*={20pt}{24pt}}
\setbeamerfont{subtitle}{size*={15pt}{19pt}}
\title[Short]{Long Title}\subtitle[Info]{Supplement}
\begin{document}
\begin{frame}\titlepage\end{frame}
\begin{frame}\insertshorttitle\quad\insertshortsubtitle\end{frame}
""",
    "inline": r"""\documentclass[notitlepage]{impebook}
\title{Inline}\author{}\date{}
\begin{document}\maketitle Body
\hbox to 5pt{\kern 11pt}
""",
    "aliases": r"""\documentclass{impeart}
\UseWriting{[file=IMPEFixture1.otf]chinese}
\pagestyle{empty}
\begin{document}
凉凉\par
{\Large 凉凉\par}
""",
    "first": r"""\documentclass{impebook}
\UseWriting{[file=IMPEFixture1.otf]chinese}
\begin{document}
\chapter{漢}Text\footnote{字}
""",
    "gap": r"""\documentclass{impeart}
\FontDeclare{scope=global,name=gap,regular=lmroman10-regular.otf,
 unicodeblocks={GreekAndCoptic},fallbackmode=strict}
\begin{document}Gap \char"0378\relax
""",
    "broken": r"""\documentclass{impeart}
\UseWriting{[file=broken.ttf]chinese}
\begin{document}\typeout{BODY-START}Text\footnote{字}
""",
    "sizes": r"""\documentclass{impeart}
\FontDeclare{scope=global,name=sample,regular=lmmono10-regular.otf,
 unicodeblocks={BasicLatin},fallbackmode=strict}
\pagestyle{empty}
\begin{document}
\directlua{
  local original=luaotfload.define_font
  samplecalls=0
  luaotfload.define_font=function(spec,...)
    if tostring(spec):find("lmmono10-regular.otf",1,true) then samplecalls=samplecalls+1 end
    return original(spec,...)
  end
}
""" + "".join(r"{\fontsize{%s}{26}\selectfont Sample\par}" % (n / 2)
              for n in list(range(16, 48)) * 2) + r"""
\directlua{texio.write_nl("term and log","SAMPLE-CALLS "..samplecalls)}
""",
    "selectors": r"""\documentclass{impeart}
\UseWriting{[font=Probe.Family]chinese}
\begin{document}
% Record the request without depending on an OS font with this name.
\directlua{
  local original=luaotfload.define_font
  luaotfload.define_font=function(spec,...)
    if tostring(spec):find("Probe.Family",1,true) then
      texio.write_nl("term and log","SELECTOR "..spec)
      return original("[IMPEFixture1.otf]:mode=harf;script=dflt;",...)
    end
    return original(spec,...)
  end
}
\char"6F22\par
\Writing{[file=IMPEFixture3.otf]chinese}{\char"6F22}
""",
    "rotation": r"""\documentclass{impeart}
\UseFont{egyptian,khitan_small}
\begin{document}
\IMPEEgyptianText{𓀒︃}
\IMPEEgyptianText{𓆓𓐳𓂧}
\KHS{𘬁𘬂𘬃}
""",
}
(out / "broken.ttf").write_bytes(b"Invalid font fixture")


def check(name):
    try:
        source = out / (name + ".tex")
        source.write_text(cases[name] + r"\end{document}" + "\n", encoding="utf8")
        # A second pass populates the table of contents.
        for _ in range(2 if name == "book" else 1):
            proc = subprocess.run(["lualatex", "-recorder", "-no-shell-escape", "-interaction=nonstopmode",
                                   "-halt-on-error", source.name], env=env, cwd=out,
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            log = source.with_suffix(".log").read_text(encoding="utf8", errors="replace")
            if name == "broken":
                boundary = re.search(r"(?m)^BODY-START$", log)
                assert proc.returncode != 0 and boundary, log[-1300:]
                assert re.search(r"(?m)^! \[IMPE-FONT-MISSING\]", log[boundary.end():]), log[-1300:]
                assert not source.with_suffix(".pdf").exists()
                print("broken passed")
                return True
            assert not proc.returncode, proc.stdout[-1300:]
        assert "IMPE-FONT-MISSING" not in log and "Cannot verify CJK" not in log
        assert "duplicate destination" not in log.lower() and "duplicate ignored" not in log.lower()
        with pymupdf.open(source.with_suffix(".pdf")) as pdf:
            pages = [page.get_text().strip() for page in pdf]
            spans = [s for s in pdf[0].get_texttrace()]
            families = {s["font"] for s in spans}
            if name == "book":
                cover = pages[0]
                assert all(t in cover for t in ("Collected Essays", "Alice", "Bob", "Support note", "December")), pages
                assert not re.search(r"(?m)^i$", cover) and not pages[1], pages
                assert all(t in pages[2] for t in ("Preface", "Study", "Afterword")), pages
                assert not pages[3] and not pages[5], pages
                assert "Preface" in pages[4] and "Chapter" not in pages[4] and pages[4].endswith("v"), pages
                assert "Chapter 1" in pages[6] and pages[6].endswith("1"), pages
                assert "Running" in pages[7] and "2" in pages[7], pages
                assert "Afterword" in pages[8] and "Chapter" not in pages[8], pages
                title = [s for s in spans if abs(s["size"] - spans[0]["size"]) < .01]
                rows = sorted({round(c[2][1], 2) for s in title for c in s["chars"]})
                assert len(rows) >= 2
                assert all(abs((b-a)/title[0]["size"] - 1.2) < .01 for a, b in zip(rows, rows[1:])), rows
                assert "Overfull" not in log
            elif name == "zh":
                assert pages[0] == "文字學" and "Inner 2" in pages[1], pages
                assert abs(spans[0]["size"] * 72.27 / 72 - 26) < .02 and "IMPEFixture1" in spans[0]["font"], families
            elif name == "subtitle":
                assert pdf.metadata["title"] == "Title Line: Subtitle", pdf.metadata
                assert "—" in pages[0] and "Subtitle" in pages[0]
                sizes = {round(s["size"], 2) for s in spans if s["size"] > 12}
                assert len(sizes) == 2 and abs(min(sizes)/max(sizes) - .82) < .001, sizes
            elif name == "theme":
                assert "Short" in pages[1] and "Info" in pages[1]
                assert "Supplement" in pages[0] and "—" in pages[0]
                assert {20, 15} <= {round(s["size"] * 72.27 / 72) for s in spans}
            elif name == "inline":
                assert len(pages) == 1 and "Body" in pages[0] and "Inline" in pages[0]
                assert r"Overfull \hbox (6.0pt too wide)" in log
            elif name == "aliases":
                chars = [c for s in spans for c in s["chars"]]
                assert pages == ["\u51c9\uf979\n\u51c9\uf979"], ascii(pages)
                assert len(chars) == 4 and len({c[1] for c in chars}) == 1, chars
                assert len({round(s["size"]) for s in spans}) == 2
                assert all("IMPEFixture1" in f for f in families), families
            elif name == "first":
                assert "漢" in pages[0] and "字" in pages[0], pages
                assert len({round(s["size"]) for s in spans if "IMPEFixture1" in s["font"]}) == 2, families
            elif name == "gap":
                assert "Missing character:" in log and "lmroman10" in log and "Gap" in pages[0]
            elif name == "sizes":
                count = int(re.search(r"SAMPLE-CALLS (\d+)", log)[1])
                print("32 sizes, 64 samples, loader calls:", count)
                assert count == 32 and sum(t.count("Sample") for t in pages) == 64
            elif name == "selectors":
                assert "SELECTOR name:Probe.Family:" in log
                assert all(any(k in f for f in families) for k in ("IMPEFixture1", "IMPEFixture3")), families
            elif name == "rotation":
                assert "approximate sign" not in log and "Missing character:" not in log
                assert all(t in pages[0] for t in ("𓀒︃", "𓆓𓐳𓂧", "𘬁𘬂𘬃")), ascii(pages)
                assert all(any(k in f for f in families) for k in ("Egyptian", "Khitan")), families
        print(name, "passed")
        return True
    except Exception:
        traceback.print_exc()
        return False


with ThreadPoolExecutor(max_workers=4) as pool:
    results = list(pool.map(check, sys.argv[1:] or cases))
sys.exit(int(not all(results)))
