"""Inspect embedded faces, output glyphs and preamble override loading."""
from pathlib import Path
import subprocess
import sys
import pymupdf

root = Path(sys.argv[1]).resolve()
public = "--public" in sys.argv
for name, expected in [
    ("default-fonts", ["LibertinusSerif-Regular", "LibertinusSerif-Bold",
                       "LibertinusSerif-Italic", "LibertinusSans-Regular",
                       "LMMono10-Regular", "LMMonoLt10-Bold", "LMMono10-Italic",
                       "LMMonoLt10-BoldOblique"] + (
        ["NotoSerifCJKtc"] if public else [
            "ShangguSerif-Regular", "ShangguSerif-Bold", "ShangguSans-Regular", "LXGWWenKaiTC-Regular"])),
    ("default-override", ["CMUSerif", "CMUSansSerif", "CMUTypewriter"]),
]:
    with pymupdf.open(root / (name + ".pdf")) as doc:
        traces = doc[0].get_texttrace()
        fonts = {s["font"] for s in traces}
        assert all(any(e in f for f in fonts) for e in expected), (name, fonts)
        assert not any(c[1] == 0 for s in traces for c in s["chars"])
        if name == "default-fonts":
            assert "換行" in doc[0].get_text()
            if not public:
                for char, face in (("𠀀", "WenJinMinchoP2"), ("𰀀", "WenJinMinchoP3")):
                    assert any(s["font"].startswith(face) and
                               any(c[0] == ord(char) for c in s["chars"]) for s in traces), char
        else:
            assert not any("Libertinus" in f for f in fonts), fonts
            files = (root / (name + ".fls")).read_text(errors="replace").lower()
            assert not any("libertinus" in line and line.endswith((".luc", ".otf"))
                           for line in files.splitlines() if line.startswith("input ")), name
    print(name, sorted(fonts))


def check_mono(name, preamble, face):
    source = root / (name + ".tex")
    source.write_text(preamble + r"""
\begin{document}
\texttt{Native} {\ttfamily Family}
\begin{verbatim}
Literal
\end{verbatim}
\end{document}
""", encoding="utf8")
    with source.with_suffix(".txt").open("wb") as stream:
        subprocess.run(["lualatex", "-no-shell-escape", "-recorder", "-halt-on-error",
                        "-interaction=nonstopmode", "-output-directory=" + root.as_posix(),
                        source.as_posix()], check=True, stdout=stream, stderr=subprocess.STDOUT)
    with pymupdf.open(source.with_suffix(".pdf")) as pdf:
        spans = pdf[0].get_texttrace()
        text = "".join(chr(c[0]) for s in spans if s["font"] == face for c in s["chars"])
        assert all(w in text for w in ("Native", "Family", "Literal")), (name, text)
    print(name, face)


# The queued class defaults and an explicit primary take different paths.
for preset in ("arabic", "libertinus", "cmu"):
    check_mono("mono-native-" + preset, r"""\documentclass{impebook}
\setmonofont{lmmono9-regular.otf}
\UseTemplateSet{fonts={%s}}
\UseFont{sanskrit}
""" % preset, "LMMono9-Regular")
check_mono("mono-standalone", r"""\documentclass{article}
\usepackage{impe}
\UseFont{libertinus}
""", "LibertinusMono-Regular")
