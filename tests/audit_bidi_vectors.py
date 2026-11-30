"""Audit the live TeX controller against a deterministic sample of UCD vectors.

Run from repository root. No PDF or external bidi library supplies the levels.
An unresolved vector gives a nonzero exit; this is a diagnostic, not an xfail.
"""
from hashlib import sha256
from urllib.request import urlopen
import random
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import generate_unicode_bidi as ucd


HASHES = {
    "BidiTest": "9af2f882a4ab50912e388f069a673b94eacd82fa6d07d20a3ff7f3c759e905aa",
    "BidiCharacterTest": "045b24d2c8ab066951bd32fe8c6b4de34647f72b5b1c7df0265f24ab53573e01",
}


def official_text(kind):
    path = ucd.DEFAULT_SOURCE.parent / f"{kind}-{ucd.VERSION}.txt"
    if path.exists():
        data = path.read_bytes()
    else:
        with urlopen(f"https://www.unicode.org/Public/{ucd.VERSION}/ucd/{kind}.txt", timeout=60) as response:
            data = response.read()
    if sha256(data).hexdigest() != HASHES[kind]:
        raise ValueError(f"Unexpected Unicode data checksum for {kind}")
    return data.decode("utf8")


def vectors(kind, values):
    levels = order = []
    brackets = ucd.bracket_tags()
    for line in official_text(kind).splitlines():
        line = line.partition("#")[0].strip()
        if not line:
            continue
        if line.startswith("@Levels:"):
            levels = line.split(":")[1].split()
        elif line.startswith("@Reorder:"):
            order = list(map(int, line.split(":")[1].split()))
        elif not line.startswith("@"):
            fields = line.split(";")
            if kind == "BidiTest":
                for bit, base in [(1, 2), (2, 0), (4, 1)]:
                    if int(fields[1], 16) & bit:
                        yield fields[0].split(), base, levels, order
            else:
                scalars = [int(cp, 16) for cp in fields[0].split()]
                types = [ucd.CLASSES[values[cp] - 1] + brackets.get(cp, "") for cp in scalars]
                yield types, int(fields[1]), fields[3].split(), list(map(int, fields[4].split()))


def reordered(levels):
    indices = [i for i, level in enumerate(levels) if level != "x"]
    for threshold in range(max((int(levels[i]) for i in indices), default=0), 0, -1):
        start = 0
        while start < len(indices):
            end = start
            while end < len(indices) and int(levels[indices[end]]) >= threshold:
                end += 1
            indices[start:end] = reversed(indices[start:end])
            start = end + 1
    return indices


def audit(kind, values):
    rng = random.Random(64)
    sample = []
    for i, case in enumerate(vectors(kind, values)):
        if i < 512:
            sample.append(case)
        else:
            j = rng.randrange(i + 1)
            if j < len(sample):
                sample[j] = case
    tex = [r"""\documentclass{article}\usepackage{bidi}
\newif\ifNextSystemInstalled\NextSystemInstalledtrue
\input{core/text/impe-bidi-controller.tex}
\input{core/text/impe-xetex-adapter.tex}
\begin{document}\ExplSyntaxOn\XeTeXinterchartokenstate=0\relax
\cs_new:Npn \ObservedLevel {
  \bool_if:NTF \g__bidi_paragraph_rtl_bool
    {\bool_if:NTF \g__bidi_auto_run_bool {2}{1}}
    {\bool_if:NTF \g__bidi_number_embedding_bool {2}{\bool_if:NTF \g__bidi_auto_run_bool {1}{0}}}}
"""]
    for k, (types, base, _, _) in enumerate(sample):
        tex.append([r"{\setLTR",r"{\setRTL","{"][base] + r"\noindent")
        prev = "boundary"
        for t in types:
            tex.append(r"\__bidi_transition:nn {%s}{%s}\typeout{OBS-%d-\ObservedLevel}" % (prev, t, k))
            prev = t
        tex.append(r"\par}")
    tex.append(r"\end{document}")
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory) / "audit.tex"
        path.write_text("\n".join(tex), encoding="utf8")
        subprocess.run(["xelatex","-halt-on-error","-interaction=batchmode", f"-output-directory={directory}", str(path)], cwd=ROOT, check=True, stdout=subprocess.DEVNULL)
        observed = [[] for _ in sample]
        for line in path.with_suffix(".log").read_text(errors="replace").splitlines():
            if line.startswith("OBS-"):
                _, k, level = line.split("-")
                observed[int(k)].append(level)
    passed = 0
    for (_, _, expected, order), actual in zip(sample, observed):
        if len(actual) != len(expected):
            raise ValueError("Incomplete TeX trace")
        comparable = ["x" if ref == "x" else got for ref, got in zip(expected, actual)]
        passed += comparable == expected and reordered(comparable) == order
    print(f"{kind}: {passed}/{len(sample)} matched levels and L2 order (X9 positions excluded)")
    return passed == len(sample)


if __name__ == "__main__":
    values, _ = ucd.parse_ucd(ucd.DEFAULT_SOURCE.read_text(encoding="utf8"))
    sys.exit(not all([audit(name, values) for name in ("BidiTest", "BidiCharacterTest")]))
