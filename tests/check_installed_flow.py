"""Exercise the installed LuaLaTeX installation in an external Unicode project."""
from pathlib import Path
import subprocess
import os
import sys
import shutil
from tempfile import TemporaryDirectory

import pymupdf

from prepare_cjk import fixtures, prepare


def check(project, engine):
    stem = "main 書"
    output = project / "輸出 files"
    chapters = project / "chapters"
    (output / "chapters").mkdir(parents=True)
    chapters.mkdir()
    font = fixtures / "IMPEFixture1.otf"
    shutil.copyfile(font, project / "\u5b57\u9ad4 1.otf")
    image = pymupdf.Pixmap(pymupdf.csRGB, pymupdf.IRect(0, 0, 16, 16), False)
    image.clear_with(0)
    image.save(str(project / "tile.png"))
    image.save(str(project / "tile.jpg"))
    with pymupdf.open() as tile:
        tile.new_page(width=16, height=16).insert_image((0, 0, 16, 16), pixmap=image)
        tile.save(project / "tile.pdf")
    (project / (stem + ".tex")).write_text(r"""
\documentclass{impeart}
\UseWriting{[file={字體 1.otf}]chinese}
\UseFeature{glyphs}
\IMPEGlyphRegister{tile}{tile.png}
\begin{document}
\include{chapters/page}
\end{document}
""", encoding="utf-8")
    (chapters / "page.tex").write_text(r"\input{chapters/content}", encoding="utf-8")
    (chapters / "content.tex").write_text(r"""
\def\sign{\IMPEGlyph[trim={.05em 0pt .05em 0pt},scale=1.1,raise=1pt]{一}}
\raggedright\parindent=0pt
A「\IMPEGlyph[圖 例.svg]{一}」、「\IMPEGlyph[圖 例.svg]{八}」。\par
\hsize=2.25em
\sign\sign\sign\sign\par
{\IMPEGlyphSetup{breakable=false}\sign\sign\sign\sign\par}
\sign\sign\IMPEGlyph[breakable=false,scale=1.1,raise=1pt,trim={.05em 0pt .05em 0pt}]{一}\par
\IMPEGlyphSetup{breakable=true}
\IMPEGlyph{tile}\IMPEGlyph{tile}\IMPEGlyph[tile.jpg]{jpg}\IMPEGlyph[tile.pdf]{pdf}\par
""", encoding="utf-8")
    fixture = (Path(__file__).parent / "fixtures/xsr-square.svg").read_text(encoding="utf-8")
    previous = None
    for inset in (10, 20):
        (project / "圖 例.svg").write_text(fixture.replace("M10 10", f"M{inset} 10")
                                      .replace("L10 90", f"L{inset} 90"), encoding="utf-8")
        cmd = ([engine, "-lualatex", "-g", "-outdir=" + output.name] if engine == "latexmk" else
               [engine, "-no-shell-escape", "-output-directory=" + output.name])
        command = cmd + ["-interaction=nonstopmode", "-halt-on-error", stem + ".tex"]
        result = subprocess.run(command, cwd=project, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT)
        output_bytes = result.stdout
        sys.stdout.buffer.write(output_bytes)
        # Windows runscript.tlu passes ANSI arguments to Perl. Only classify
        # the known 4.90 failure before TeX starts, with direct proof above.
        if (engine == "latexmk" and os.name == "nt" and result.returncode == 10
                and inset == 10 and not (output / (stem + ".log")).exists()
                and all(part in output_bytes for part in (
                    b"CP1252", b"Version 4.90", b"Wildcards in file names",
                    b"latexmk.pl", b"-outdir=?? files", b"main ?.tex"))
                and b"This is LuaHBTeX" not in output_bytes):
            print("::warning::Windows CP1252 corrupted Unicode arguments before "
                  "latexmk 4.90 launched TeX. Use direct LuaLaTeX.")
            return False
        result.check_returncode()
        assert (output / "chapters/page.aux").exists()
        with pymupdf.open(output / (stem + ".pdf")) as pdf:
            page = pdf[0]
            text = page.get_text()
            assert "XSR-hidden" not in text and "」" in text, text
            boxes = [d["rect"] for d in page.get_drawings() if d["fill"] is not None]
            rows = {}
            for rect in boxes:
                rows.setdefault(round(rect.y0, 1), []).append(rect)
            assert list(map(len, rows.values())) == [2, 2, 2, 4, 1, 2], rows
            assert all(abs(hit.y0 - boxes[0].y0) < boxes[0].height
                       for hit in page.search_for("」"))
            em = boxes[0].height / .8
            tiles = [pymupdf.Rect(info["bbox"]) for info in page.get_image_info()]
            assert len(tiles) == 4 and tiles[2].y0 > tiles[0].y0
            for a, b in (tiles[:2], tiles[2:]):
                assert abs(a.y0-b.y0) < .05 and abs(b.x0-a.x0-1.056*em) < .05
            assert abs(boxes[2].height - em*.88) < .05
            for row in list(rows.values())[1:]:
                for a, b in zip(row, row[1:]):
                    assert abs(b.x0-a.x0-em) < .05, (a, b, em)
            if previous:
                assert boxes[0].width < previous
            previous = boxes[0].width
    return True


def check_missing_fonts(project):
    missing = "IMPE-absent-font-200.ttf"
    cases = {
        "egyptian": (r"\UseWriting{[file=%s]egyptian}", "\U00013000\U00013430\U00013050"),
        "khitan": (r"\UseWriting{[file=%s]khitan-small}", "\U00018b01\U00018b02"),
        "strict": (r"\FontDeclare{scope=global,name=strictprobe,regular=%s,"
                   r"unicodeblocks={GreekAndCoptic},fallbackmode=strict}", "\u03b1"),
        "local": (r"\FontDeclareLocalDefault{name=localprobe,command=LocalProbe,"
                  r"regular=%s,fallbackmode=strict}", r"\LocalProbe{Test}"),
        "soft": (r"\FontDeclareLocalDefault{name=softprobe,command=SoftProbe,"
                 r"regular=%s,fallbackmode=soft}", r"\SoftProbe{Fallback}"),
        "route": (r"\FontDeclare{scope=global,name=routeprobe,regular=%s,"
                  r"unicodeblocks={BasicLatin},fallbackmode=soft}", "Fallback"),
    }

    def run(name, setup, body):
        source = project / (name + ".tex")
        source.write_text(r"\documentclass{impeart}" + "\n" + setup +
                          r"\begin{document}\typeout{IMPE-BODY}" + "\n" + body +
                          "\n" + r"\end{document}", encoding="utf-8")
        result = subprocess.run(["lualatex", "-no-shell-escape", "-recorder",
                                 "-interaction=nonstopmode", "-halt-on-error", source.name],
                                cwd=project, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        log = "".join(source.with_suffix(".log").read_text(
            encoding="utf-8", errors="replace").split())
        assert "IMPE-BODY" in log, (name, result.stdout[-1600:])
        before, after = log.split("IMPE-BODY", 1)
        assert "IMPE-FONT-MISSING" not in before and "couldnotberesolved" not in before
        return result.returncode, after

    # A failed lookup during activation must not hide behind soft fallback.
    guard = r"""
\directlua{
  local original=luaotfload.define_font
  luaotfload.define_font=function(spec,...)
    assert(not tostring(spec):find("IMPE-absent",1,true),"early lookup")
    return original(spec,...)
  end
}
"""
    unused = "\n".join(fmt % missing for key, (fmt, _) in cases.items() if key != "route")
    status, log = run("unused", guard + unused, r"""Test
\directlua{
  assert(not impe.renderer)
  for id,f in font.each() do
    assert(not (f.filename or ""):find("IMPE-absent",1,true))
  end
}""")
    assert status == 0 and missing not in log and "IMPE-FONT-MISSING" not in log, log[-1200:]
    assert missing not in (project / "unused.fls").read_text(errors="replace")
    for name, (fmt, body) in cases.items():
        status, log = run(name, fmt % missing, body)
        assert missing in log, (name, log[:1200])
        if name in ("soft", "route"):
            assert status == 0 and "Missingcharacter:" not in log, (name, log[:1200])
            warning = "FallingbacktoLaTeXdefaultfamilies" if name == "soft" else "IMPEWarning:[IMPE-FONT-MISSING]"
            assert warning in log, (name, log[:1200])
            with pymupdf.open(project / (name + ".pdf")) as pdf:
                assert "Fallback" in pdf[0].get_text()
                assert any("LibertinusSerif" in t["font"] for t in pdf[0].get_texttrace())
        else:
            assert status != 0 and "[IMPE-FONT-MISSING]" in log, (name, log[:1200])
            assert not (project / (name + ".pdf")).exists()
    print("Installed font lifecycle passed")


if __name__ == "__main__":
    prepare()
    failures = []
    for engine in ("lualatex", "latexmk"):
        with TemporaryDirectory(prefix="IMPE \u6e2c\u8a66 ") as folder:
            try:
                if check(Path(folder), engine):
                    print(engine, "Unicode paths and asset refresh passed")
            except (subprocess.CalledProcessError, AssertionError, OSError) as exc:
                failures.append((engine, exc))
    with TemporaryDirectory() as folder:
        check_missing_fonts(Path(folder))
    if failures:
        raise RuntimeError(failures)
