"""Build separate bindings so a successful earlier declaration cannot mask a missing route."""
from pathlib import Path
import subprocess
import sys

import fitz

out = Path(sys.argv[1]).resolve()
public = "--public" in sys.argv
mong = "ᠮᠣᠩᠭᠣᠯ ᠪᠢᠴᠢᠭ"
controls = "ᠠ᠋ᠨ ᠨ᠎ᠠ ᠠ‍ᠨ ᠠ‌ᠨ ᠮᠣᠩᠭᠣᠯ\u202fᠤᠨ"
white = "NotoSansMongolian" if public else "MongolianWhite"
cases = [
    ("mongolian", "mongolian", "MO", white, mong, controls),
    ("mongolian_baiti", "[monbaiti]mongolian", "MOb", "MongolianBaiti", mong, controls),
    ("manchu", "[abxy]mongolian", "MC", "AbkaiXanyan", "ᠮᠠᠨᠵᡠ ᡤᡳᠰᡠᠨ", "ᠪᡳᡨᡥᡝ ‍ᡳ ᠮᠠᠨᠵᡠ\u202fᡳ"),
    ("uyghur", "old-uyghur", "UY", "NotoSerifOldUyghur", "𐽳𐽶𐽲𐽳𐽾 𐽰𐽶𐾁𐽶", "𐽳𐽶𐽲𐽳𐽾\u00a0𐽰𐽶𐾁𐽶"),
]


def build(name, declaration, body):
    path = out / f"vertical-{name}.tex"
    path.write_text(rf"""\documentclass[lang=zh]{{impeart}}
{declaration}
\begin{{document}}\pagestyle{{empty}}\raggedright
{body}
\end{{document}}
""", encoding="utf-8")
    subprocess.run(["lualatex", "-no-shell-escape", "-halt-on-error", "-recorder",
                    "-interaction=nonstopmode", f"-output-directory={out.as_posix()}",
                    path.as_posix()], check=True, stdout=subprocess.DEVNULL, timeout=120)
    log = path.with_suffix(".log").read_text(encoding="utf-8", errors="replace")
    for error in ("Missing character:", "Overfull", "IMPE-FONT-MISSING"):
        assert error not in log, (name, error)
    return fitz.open(path.with_suffix(".pdf"))


def trace(page):
    return [(s["font"], s["dir"], gid, x, y) for s in page.get_texttrace()
            for _, gid, (x, y), _ in s["chars"]]


def check(name, declaration, cmd, font, words, special):
    # Pages 1 and 2 must agree down to the glyph and line positions,
    # including the surrounding baseline and the line after the final word.
    def sample(prefix):
        narrow = words.replace(" ", "\u2009")
        tied = words.replace(" ", "~")
        repeated = " ".join([words] * 7)
        return rf"""前 A{prefix}{{{words}}}B 後\par
{prefix}{{{special}}}\par
{prefix}{{{narrow} {tied}}}\par
\hbox{{{prefix}{{{words}}}}}\par
\begingroup\hsize=7em {prefix}{{{repeated}}}\par
\ifnum\prevgraf<2 \errmessage{{Expected a line break between words}}\fi\endgroup
End\newpage{{}}"""

    body = sample("") + sample("\\" + cmd + "v") + rf"""
\{cmd}{{{words}}}\par
\textbf{{{words}}}\par\textit{{{words}}}\par\textbf{{\textit{{{words}}}}}"""
    with build(name, declaration, body) as pdf:
        assert len(pdf) == 3, name
        auto, explicit, styles = map(trace, pdf)
        direction = (0, -1 if cmd == "UY" else 1)
        assert len(auto) == len(explicit) and auto, name
        for a, b in zip(auto, explicit):
            assert a[:3] == b[:3] and a[2] != 0, (name, a, b)
            assert abs(a[3] - b[3]) < .02 and abs(a[4] - b[4]) < .02, (name, a, b)
        rotated = [a for a in auto if a[1] != (1, 0)]
        assert rotated and all(a[0].startswith(font) and a[1] == direction for a in rotated), name
        assert pdf[0].get_pixmap().samples == pdf[1].get_pixmap().samples, name
        assert any(a[0].startswith(font) and a[1] == (1, 0) for a in styles), name
        assert all(a[2] != 0 for a in styles)
        styled = {a[0] for a in styles if a[1] == direction}
        assert styled, name
        if not public and cmd == "MO" and name != "writing-MO":
            assert {"MongolianTitle", "MongolianWriting", "MongolianArt"} <= styled, styled
        if cmd == "MC":
            assert "AbkaiXanyanBold" in styled, styled
    print("PASS", name, flush=True)


for preset, profile, cmd, font, words, special in (cases[:1] if public else cases):
    check("font-" + cmd, rf"\UseFont{{{preset}}}", cmd, font, words, special)
    check("writing-" + cmd, rf"\UseWriting{{{profile}}}", cmd, font, words, special)
    check("template-" + cmd, rf"\UseTemplateSet{{fonts={{{preset}}}}}", cmd, font, words, special)

# Use an unrelated range and custom anchor to test the metadata path.
with build("reverse", r"""
\DeclareRangeCodepointKey{probe}{"0041}{"0046}
\FontRegisterFamily{id=reverse,rangeprofile=probe,command=RV,name=rev,
  regular=lmroman10-regular.otf,layout=vertical,verticalstrategy=rtl,
  verticalrotation=90,verticalorigin=c,verticaltopcorrection=3pt}
\UseFont{reverse,mongolian}
""", r"AB CD EF\newpage\RVv{AB CD EF}") as pdf:
    assert len(pdf) == 2 and pdf[0].get_pixmap().samples == pdf[1].get_pixmap().samples
    assert "".join(pdf[0].get_text().split()) == "EFCDAB"

with build("horizontal", r"\UseWriting{[writing=horizontal]mongolian}\UseFont{mongolian}",
           mong) as pdf:
    rows = trace(pdf[0])
    assert rows and all(a[0].startswith(white) and a[1] == (1, 0) for a in rows)

if not public:
    for first, second, font in [("manchu", "mongolian", "AbkaiXanyan"),
                                ("mongolian", "manchu", white)]:
        with build("first-" + first, rf"\UseFont{{uyghur,{first},{second}}}",
                   r"ᠮᠠᠨ\par\MO{ᠮᠠᠨ}\par\MC{ᠮᠠᠨ}") as pdf:
            rows = trace(pdf[0])
            assert rows[0][:2] == (font, (0, 1)), rows
            assert {a[0] for a in rows if a[1] == (1, 0)} == {white, "AbkaiXanyan"}

    with build("override", r"""
\DeclareWriting{custom}{[monbaiti,writing=vertical,bold={file={\CatalogFontRoot/manchu/Ab-Xy_B.ttf}}]mongolian}
\UseFont{custom}""", r"ᠮᠠᠨ\par\textbf{ᠮᠠᠨ}") as pdf:
        assert {(a[0], a[1]) for a in trace(pdf[0])} == {
            ("MongolianBaiti", (0, 1)), ("AbkaiXanyanBold", (0, 1))}
print("IMPE-TEST-VERTICAL-GLOBAL-PASS")
