"""Exercise the installed LuaLaTeX installation in an external Unicode project."""
from pathlib import Path
import subprocess
import os
import sys
import shutil
from tempfile import TemporaryDirectory

import pymupdf


def check(project, engine):
    stem = "main 書"
    output = project / "輸出 files"
    chapters = project / "chapters"
    (output / "chapters").mkdir(parents=True)
    chapters.mkdir()
    font = subprocess.check_output(["kpsewhich", "FandolSong-Regular.otf"], text=True).strip()
    shutil.copyfile(font, project / "\u5b57\u9ad4 1.otf")
    image = pymupdf.Pixmap(pymupdf.csRGB, pymupdf.IRect(0, 0, 16, 16), False)
    image.clear_with(0)
    image.save(str(project / "tile.png"))
    (project / (stem + ".tex")).write_text(r"""
\documentclass{impeart}
\UseWriting{[file={字體 1.otf}]chinese}
\UseFeature{glyphs}
\IMPEGlyphRegister{tile}{tile.png}
\IMPEGlyphSetup{breakable=true}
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
\IMPEGlyph{tile}\IMPEGlyph{tile}\IMPEGlyph{tile}\IMPEGlyph{tile}\par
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
    for name in ("egyptian", "khitan-small"):
        source = project / (name + ".tex")
        source.write_text(r"\documentclass{impeart}"
                          + r"\UseWriting{[file=IMPE-absent-font-115.ttf]" + name + r"}\begin{document}Test\end{document}",
                          encoding="utf-8")
        result = subprocess.run(["lualatex", "-interaction=nonstopmode", "-halt-on-error", source.name],
                                cwd=project, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        assert result.returncode and b"IMPE-absent-font-115.ttf" in b"".join(result.stdout.split()), result.stdout


if __name__ == "__main__":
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
