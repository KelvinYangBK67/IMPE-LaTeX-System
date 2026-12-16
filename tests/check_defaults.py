"""Inspect embedded faces, output glyphs and preamble override loading."""
from pathlib import Path
import sys
import pymupdf

root = Path(sys.argv[1])
public = "--public" in sys.argv
for name, expected in [
    ("default-fonts", ["LibertinusSerif-Regular", "LibertinusSerif-Bold",
                       "LibertinusSerif-Italic", "LibertinusSans-Regular",
                       "LibertinusMono-Regular"] + (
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
        else:
            assert not any("Libertinus" in f for f in fonts), fonts
            files = (root / (name + ".fls")).read_text(errors="replace").lower()
            assert not any("libertinus" in line and line.endswith((".luc", ".otf"))
                           for line in files.splitlines() if line.startswith("input ")), name
    print(name, sorted(fonts))
