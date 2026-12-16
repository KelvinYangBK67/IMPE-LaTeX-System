"""Inspect actual PDF runs, sizes, extraction and baseline geometry."""
import sys
from pathlib import Path
import fitz

root = Path(sys.argv[1])
doc = fitz.open(root / "chinese-emphasis.pdf")
page = doc[0]
rows = [line["spans"] for block in page.get_text("dict")["blocks"]
        for line in block.get("lines", [])]
assert not any(c[1] == 0 for t in page.get_texttrace() for c in t["chars"])
base = rows[0][0]["size"]
kai = "LXGWWenKaiTC-Regular"
reg, bold = "ShangguSerif-Regular", "ShangguSerif-Bold"
for i, face in enumerate([reg, kai, "LXGWWenKaiTC-Medium"]):
    assert "".join(s["text"] for s in rows[i]) == "春風國學書體，龍門臺灣。"
    assert all(s["font"] == face and abs(s["size"] - base) < .01 for s in rows[i])
for i in [3, 4, 5, 6, *range(9, len(rows)-1)]:
    spans = rows[i]
    assert max(s["origin"][1] for s in spans) - min(s["origin"][1] for s in spans) < .02
    for s in spans:
        if s["text"].strip() == "Latin":
            assert "LibertinusSerif-" in s["font"] and "Ital" in s["font"]
            assert abs(s["size"] - base) < .01
        else:
            assert abs(s["size"] / base - .95) < .001, s
            expected = {"𠀀": "WenJinMinchoP2-Regular", "𰀀": "WenJinMinchoP3-Regular"}
            assert s["font"] == expected.get(s["text"].strip(), bold if i in (4, 6) else reg), s
assert len(rows[9:-1]) >= 3
assert "春風𠀀山𰀀。" in page.get_text().replace(" ", "")
assert [s["font"] for s in rows[7]] == [kai, reg, kai]
assert [s["font"] for s in rows[8][:4]] == [kai, bold, kai, "WenJinMinchoP0-Regular"]
assert any(s["font"].startswith("CMMI") for s in rows[8])
assert "missing U+3347F in Shanggu and WenJin" in (root/"chinese-missing.log").read_text(encoding="utf8")
core = (root/"chinese-core.log").read_text(encoding="utf8")
# An empty catalog can still resolve an installed OS face. A missing Kai
# alone must retain that face at the reduced size, even without bundled bold.
if "Install Full or configure Shanggu" in core:
    assert "Missing character:" in core
else:
    with fitz.open(root/"chinese-core.pdf") as probe:
        spans = probe[0].get_text("dict")["blocks"][0]["lines"][0]["spans"]
        assert "".join(s["text"] for s in spans) == "\u6625\u98a8"
        assert all(s["font"] in (reg, kai) for s in spans)
        if "Using reduced upright Chinese text" in core:
            assert all(s["font"] == reg and abs(s["size"] - 10 * 72 / 72.27 * .95) < .02
                       for s in spans)
print("IMPE-TEST-CHINESE-EMPHASIS-PASS")
