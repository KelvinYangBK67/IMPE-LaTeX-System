"""Verify extraction and actual PDF glyphs against the unbreakable hbox."""
from pathlib import Path
import sys

import fitz

root = Path(sys.argv[1])
word = "संस्कृतव्याकरणशास्त्रम्"
with fitz.open(root / "sanskrit-linebreaking.pdf") as doc:
    assert len(doc) == 1
    page = doc[0]
    lines = page.get_text().splitlines()
    assert lines[:4] == [word, word, "संस्कृतव्याकरण", "शास्त्रम्"], lines
    assert len(lines) >= 7 and "".join(lines[4:]) == "कनकवलयभ्रंशरिक्तप्रकोष्ठः", lines
    rows = {}
    for span in page.get_texttrace():
        for cp, gid, (x, y), _ in span["chars"]:
            assert gid != 0
            rows.setdefault(round(y, 1), []).append((span["font"], cp, gid, x))
    ref, unbroken, first, second = list(rows.values())[:4]
    assert len(ref) == len(unbroken) == len(first) + len(second)
    for a, b, c in zip(ref, unbroken, first + second):
        assert a[:3] == b[:3] == c[:3], (a, b, c)
        assert abs(a[3] - b[3]) < .02, (a, b)

for name in ("linebreaking", "scope", "writing", "beamer", "missing"):
    log = (root / f"sanskrit-{name}.log").read_text(encoding="utf-8")
    tag = "LINEBREAK" if name == "linebreaking" else name.upper()
    assert f"IMPE-TEST-SANSKRIT-{tag}-PASS" in log, name
    assert "Overfull" not in log and "Missing character" not in log, name
    assert log.count("hyphen-sanskrit") == int(name == "missing"), name
print("IMPE-TEST-SANSKRIT-PDF-PASS")
