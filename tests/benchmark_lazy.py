"""Run from the source root. See docs/migration/lazy-loading.md."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

from benchmark import cases, measure


def workloads(out):
    catalog = Path("catalog/impe-fonts-catalog.tex").read_text(encoding="utf8")
    ids = re.findall(r"^  id = (\w+),", catalog, re.M)
    scripts = "arabic hebrew sanskrit tibetan mongolian egyptian khitan_small cuneiform thai armenian".split()
    local = ["noto", "times", "gentium", "charis", "libertinus", "mlmodern"]
    scripts += [x for x in ids if x not in scripts + local + ["cmu", "sim"]]
    all_fonts = (r"\UseFonts{%s}\UseFonts{%s}[local]" %
                 (",".join(scripts), ",".join(local)))
    features = r"\UseFeatures{math,tables,image,drawing,glyphs,headers,index,citations,hyperlinks}"
    setups = [
        "", r"\usepackage{fontspec}", "",
        "\n".join(r"\DeclareWriting{probe%d}{[file=lmroman10-regular.otf]latin}" % i
                  for i in range(50)),
        r"\UseFonts{%s}" % ",".join(scripts[:10]),
        r"\UseFonts{%s}" % ",".join(scripts[:30]),
        all_fonts, features, all_fonts + features, "",
    ]
    for name, setup in zip("ABCDEFGHIJ", setups):
        cls = "{article}" if name in "AB" else ("[lang=zh]{impeart}" if name == "J" else "{impeart}")
        yield name, cls, setup, "Hello world."
    yield "styles", "{impeart}", r"\UseFont{noto}[local]", (
        r"\Font{noto}{A \textbf{B} \textit{C} \textsf{D} \texttt{E}} " * 120)
    for name, setup, body in cases(out):
        yield name, "{impeart}", setup, body


PROBE = r"""
\directlua{
  luatexbase.add_to_callback("finish_pdffile",function()
    local files,n,k={},0,0
    for id,f in font.each() do
      n=n+1
      if f.filename and not files[f.filename] then
        files[f.filename]=true
        k=k+1
        texio.write_nl("log","IMPE-file "..f.filename)
      end
    end
    texio.write_nl("log","IMPE-count "..n.." "..k)
  end,"impe.benchmark")
}
"""


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("out", type=Path)
    parser.add_argument("--runtime", type=Path, default=Path("."))
    parser.add_argument("--only", nargs="+")
    parser.add_argument("--rounds", type=int, default=1)
    parser.add_argument("--mk", action="store_true")
    args = parser.parse_args()
    out = args.out
    out.mkdir(parents=True)
    (out / "impe.local.tex").write_text(
        r"\SetCatalogFontRoot{%s}" % Path("assets/fonts").resolve().as_posix(), encoding="utf8")
    os.environ["TEXINPUTS"] = os.pathsep.join(
        [out.as_posix(), (args.runtime / "package").as_posix(), args.runtime.as_posix(), ""])
    failed = False
    for name, cls, setup, body in workloads(out):
        if args.only and name not in args.only:
            continue
        src = out / (name + ".tex")
        src.write_text("\\documentclass" + cls + "\n" + setup + PROBE +
                       "\\begin{document}\n" + body + "\n\\end{document}\n", encoding="utf8")
        dest = out / name
        dest.mkdir()
        cmd = (["latexmk", "-lualatex", "-synctex=1", "-g", "-outdir=" + dest.as_posix()]
               if args.mk else ["lualatex", "-synctex=1", "-output-directory=" + dest.as_posix()])
        cmd += ["-interaction=nonstopmode", "-halt-on-error", src.as_posix()]
        for i in range(args.rounds):
            log = out / f"{name}-{i}.txt"
            result = measure(cmd, log)
            result.update(case=name, run=i, mk=args.mk,
                          engines=log.read_bytes().count(b"This is LuaHBTeX"))
            if not result["status"]:
                data = (dest / (name + ".log")).read_bytes()
                counts = re.search(rb"IMPE-count (\d+) (\d+)", data)
                pdf = dest / (name + ".pdf")
                text = subprocess.check_output(["pdftotext", str(pdf), "-"])
                result.update(instances=int(counts[1]), sources=int(counts[2]),
                              engine_fonts=int(re.search(rb"(\d+) fonts using", data)[1]),
                              pdf=pdf.stat().st_size, missing=data.count(b"Missing character:"),
                              text=hashlib.sha256(text).hexdigest())
            print(json.dumps(result), flush=True)
            if result["status"]:
                failed = True
                break
    raise SystemExit(int(failed))


if __name__ == "__main__":
    main()
