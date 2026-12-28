"""Measure native verbatim blocks relative to the current text margin."""
from pathlib import Path
import os
import subprocess
import sys
import pymupdf

out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
root = Path(__file__).resolve().parents[1]
env = dict(os.environ, TEXINPUTS=os.pathsep.join(
    [(root / "package").as_posix(), root.as_posix(), os.environ.get("TEXINPUTS", "")]))
body = r"""
\noindent\texttt{Margin}\par

Body

\begin{verbatim}
First
Next
  Two
    Four

        Eight
\end{verbatim}

After

\begin{verbatim*}
Star
\end{verbatim*}
\noindent\verb|Inline|\par
\noindent\verb*|Visible|\par
\noindent\texttt{Mono \textbf{Bold} \textit{Italic} \textbf{\textit{Both}}}\par
"""
nested = ("itemize", "enumerate", "description", "quote", "quotation", "minipage")


def check(cls, lang):
    slides = cls == "impebeamer"
    name = f"verbatim-{cls}-{lang}"
    src = out / (name + ".tex")
    text = rf"\documentclass[lang={lang}]{{{cls}}}" + "\n" + r"\begin{document}" + "\n"
    if slides:
        text += "\\begin{frame}[fragile]\n\\scriptsize\n"
    text += body
    if not slides:
        text += "\\newpage\n"
        for i, environment in enumerate(nested):
            text += "\\begin{" + environment + "}"
            if i < 3:
                text += r"\item[Label]Item\par"
            if environment == "minipage":
                text += r"{.6\linewidth}"
            text += r"\noindent\texttt{Base%d}\par" % i + "\n"
            text += "\\begin{verbatim}\nCode%d\n\\end{verbatim}\n" % i
            text += "\\end{" + environment + "}\n\n"
    else:
        text += "\\end{frame}\n"
    src.write_text(text + "\\end{document}\n", encoding="utf-8")
    with src.with_suffix(".txt").open("wb") as stream:
        subprocess.run(["lualatex", "-no-shell-escape", "-halt-on-error", "-recorder",
                        "-interaction=nonstopmode", src.name], cwd=out, env=env,
                       stdout=stream, stderr=subprocess.STDOUT, check=True)
    inputs = src.with_suffix(".fls").read_text(errors="replace").replace("\\", "/").lower()
    assert (root / "core/fonts/impe-fonts-interface.tex").as_posix().lower() in inputs, name
    with pymupdf.open(src.with_suffix(".pdf")) as pdf:
        words = {w[4]: w for page in pdf for w in page.get_text("words")}
        spans = [("".join(chr(c[0]) for c in s["chars"]), s["font"])
                 for s in pdf[0].get_texttrace()]
        for token, face in (("Mono", "LMMono10-Regular"), ("First", "LMMono10-Regular"),
                            ("Bold", "LMMonoLt10-Bold"), ("Italic", "LMMono10-Italic"),
                            ("Both", "LMMonoLt10-BoldOblique")):
            assert any(token in text and font == face for text, font in spans), (name, token, spans)
    def x(key):
        return words[key][0]
    def near(a, b):
        assert abs(a-b) < .15, (name, a, b)
    margin = x("Margin")
    indent = x("Body") - margin if lang == "zh" and not slides else 0
    if lang == "zh" and not slides:
        assert 19 < indent < 23, (name, indent)
    near(x("After"), x("Body"))
    for mark in ("Inline", "Visible", "Mono"):
        near(x(mark), margin)
    step = (words["First"][2] - x("First")) / 5
    for mark, spaces in (("First", 0), ("Next", 0), ("Star", 0),
                         ("Two", 2), ("Four", 4), ("Eight", 8)):
        near(x(mark), margin + indent + spaces * step)
    if not slides:
        for i in range(len(nested)):
            near(x(f"Code{i}"), x(f"Base{i}") + indent)
    print(name, round(indent, 3), "bp", flush=True)


for case in ("impeart", "impebook", "impebeamer"):
    for language in ("zh", "en"):
        check(case, language)
