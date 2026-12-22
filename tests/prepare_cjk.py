"""Prepare test-only, independently identifiable faces. Run before standalone TeX probes."""
from pathlib import Path
import subprocess

from fontTools import subset
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parents[1]
build = root / "tests/build"
fixtures = build / "cjk"
local = root / "assets/fonts/chinese_traditional"
reference = build / "NotoSerifCJKtc-Regular.otf"
targets = set(map(ord, "漢字中文國學。／，（）、圖例「」一八凉凉"))
faces = ("NotoSerifTC-Regular", "NotoSansTC-Regular", "NotoSerifTC-Bold")


def prepare():
    fixtures.mkdir(parents=True, exist_ok=True)
    latin = subprocess.check_output(["kpsewhich", "lmroman10-regular.otf"], text=True).strip()
    with TTFont(latin) as font:
        assert targets.isdisjoint(font.getBestCmap()), "Primary face must miss the probes"
    for index, face in enumerate(faces):
        source = local / (face + ".ttf")
        if not source.exists():
            source = reference
        name = f"IMPEFixture{index + 1}"
        path = fixtures / (name + ".otf")
        # CI has one pinned Noto TC. Give the subsets different repertoires
        # and PostScript names so PDF assertions identify the selected file.
        chars = targets | {32, 65 + index}
        if not path.exists() or path.stat().st_mtime < max(source.stat().st_mtime,
                                                          Path(__file__).stat().st_mtime):
            with TTFont(source) as font:
                sub = subset.Subsetter()
                sub.populate(unicodes=chars)
                sub.subset(font)
                for record in font["name"].names:
                    if record.nameID in (1, 3, 4, 6, 16):
                        record.string = name.encode(record.getEncoding())
                if "CFF " in font:
                    cff = font["CFF "].cff
                    cff.fontNames[0] = name
                    top = cff.topDictIndex[0]
                    top.FullName = top.FamilyName = name
                    if hasattr(top, "FDArray"):
                        for i, fd in enumerate(top.FDArray):
                            fd.FontName = f"{name}-{i}"
                font.save(path)
        with TTFont(path) as font:
            cmap = font.getBestCmap()
            assert chars <= cmap.keys(), (source, chars - cmap.keys())
            assert cmap[0x51C9] == cmap[0xF979], source
            assert font["name"].getDebugName(6) == name
        print(name, source)


if __name__ == "__main__":
    prepare()
