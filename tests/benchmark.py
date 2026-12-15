"""Run from repository root with psutil. Output root must be fresh."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import time

import psutil


def cases(out):
    yield "latin", "", "Regular text and a short paragraph. " * 120
    yield "han", r"\UseFont{shanggu}", "中文排版，標點與換行。「測試」" * 800
    yield "mixed", r"\UseFonts{sanskrit,arabic}", "Text संस्कृतम् العربية " * 100
    yield "local", r"\UseFont{sanskrit}", r"Text \Font{sanskrit}{संस्कृतम्} " * 240
    yield "egypt", r"\UseFont{egyptian}", "𓀀𓐰𓁐 " * 100
    yield "khitan", r"\UseFont{khitan_small}", r"\KHS{𘬁𖿤𘬂𘬃} " * 100
    glyph = r"\UseFeature{glyphs}"
    repeat = glyph + r"\IMPEGlyphRegister{sign}{tests/fixtures/xsr-square.svg}"
    yield "repeat", repeat, r"\IMPEGlyph{sign} " * 200
    defs, body = [], []
    for i in range(100):
        path = out / f"g{i}.svg"
        path.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120"><path d="M1 1 L110 1 L10 {10+i} Z"/></svg>')
        defs.append(r"\IMPEGlyphRegister{g%d}{%s}" % (i, path.as_posix()))
        body.append(r"\IMPEGlyph{g%d} " % i)
    yield "distinct", glyph + "\n".join(defs), " ".join(body)
    yield "combined", repeat + r"\UseFonts{sanskrit,egyptian,khitan_small}", (
        r"Text \SA{संस्कृतम्} 𓀀𓐰𓁐 \KHS{𘬁𘬂} \IMPEGlyph{sign}\par" + "\n") * 180


def measure(cmd, log):
    peak, cpu = 0, {}
    start = time.perf_counter()
    with log.open("wb") as stream:
        process = psutil.Popen(cmd, stdout=stream, stderr=subprocess.STDOUT)
        while process.poll() is None:
            rss = 0
            try:
                for p in [process] + process.children(recursive=True):
                    with p.oneshot():
                        rss += p.memory_info().rss
                        t = p.cpu_times()
                        cpu[p.pid, p.create_time()] = t.user + t.system
            except (psutil.NoSuchProcess, psutil.AccessDenied):
                pass
            peak = max(peak, rss)
            time.sleep(.05)
    return dict(status=process.wait(), wall=round(time.perf_counter()-start, 3),
                cpu=round(sum(cpu.values()), 3), rss=peak)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("out", type=Path)
    parser.add_argument("--baseline", action="store_true")
    parser.add_argument("--rounds", type=int, default=3)
    parser.add_argument("--cmu", action="store_true", help="explicit 1.1.5 Latin preset")
    parser.add_argument("--only", nargs="+", help="restrict to named workloads")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    inputs = [".", "./package"]
    if args.baseline:
        inputs.append("./vendor/xsr/tex//")
        os.environ["PYTHONPATH"] = str(Path("vendor/xsr/src").resolve())
    os.environ["TEXINPUTS"] = os.pathsep.join(inputs + [""])
    for name, setup, body in cases(args.out):
        if args.only and name not in args.only:
            continue
        if args.cmu:
            setup = r"\UseFont{cmu}[global]" + setup
        src = args.out / (name + ".tex")
        src.write_text("\\documentclass{impeart}\n" + setup + "\n\\begin{document}\n"
                       + body + "\n\\end{document}\n", encoding="utf8")
        dest = args.out / name
        dest.mkdir()
        cmd = ([sys.executable, "scripts/impe_build.py", str(src), "--output-dir", str(dest)]
               if args.baseline else ["latexmk", "-lualatex", "-synctex=1", "-g",
                                      "-interaction=nonstopmode", "-halt-on-error",
                                      "-outdir="+str(dest), str(src)])
        for i in range(args.rounds):
            result = measure(cmd, args.out / f"{name}-{i}.txt")
            pdf = dest / (name + ".pdf")
            aux = [p.stat().st_size for p in dest.rglob("*") if p.is_file() and p != pdf]
            result.update(case=name, run=i, files=len(aux), aux=sum(aux),
                          pdf=pdf.stat().st_size if pdf.exists() and not result["status"] else None)
            print(json.dumps(result), flush=True)
            if result["status"]:
                break


if __name__ == "__main__":
    main()
