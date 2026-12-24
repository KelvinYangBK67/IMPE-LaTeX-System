"""Validate the actual candidate archives against sources and font notices."""
import hashlib
from pathlib import Path
import re
import sys
import zipfile


def release_text(src):
    # The release writer canonicalizes all TeX, Lua and notice text to LF.
    # Require exact archive bytes after applying that policy to the source.
    return src.read_bytes().replace(b"\r\n", b"\n").replace(b"\r", b"\n")


root = Path(sys.argv[1])
version = Path("VERSION").read_text().strip()
manifest = {s for s in Path("font_licenses/approved-public-fonts.txt").read_text().splitlines()
            if s and not s.startswith("#")}
notices = Path("font_licenses/FONT-NOTICES.md").read_text(encoding="utf-8")
hashes = dict(re.findall(r"^\| \x60(assets/fonts/[^\x60]+)\x60 \| \x60([0-9a-f]{64})\x60 \|$", notices, re.M))
assert manifest == set(hashes)
for flavor in ("core", "full"):
    path = root / f"IMPE-LaTeX-System-v{version}-{flavor}.zip"
    with zipfile.ZipFile(path) as archive:
        assert archive.testzip() is None
        names = set(archive.namelist())
        assert len(names) == len(archive.namelist())
        assert not any(n.startswith("/") or ".." in n.split("/") for n in names)
        assert f"v{version} ({flavor})" in archive.read("RELEASE.txt").decode()
        for folder in ("core", "catalog", "modules", "package"):
            for src in Path(folder).rglob("*"):
                if src.suffix not in (".lua", ".tex", ".sty", ".cls"):
                    continue
                key = src.name if folder == "package" else src.as_posix()
                assert archive.read(key) == release_text(src), key
        assert not any(n.lower().endswith((".py", ".pyc")) for n in names)
        for name in ("install.ps1", "install.sh", "configure_vscode.ps1"):
            assert archive.read(name) == release_text(Path("scripts") / name), name
        fonts = {n for n in names if Path(n).suffix.lower() in (
            ".ttf", ".otf", ".ttc", ".woff", ".woff2")}
        assert fonts == (manifest if flavor == "full" else set())
        assert not any("/sim/" in n.lower() or "fandol" in n.lower() for n in fonts)
        for key in fonts:
            assert hashlib.sha256(archive.read(key)).hexdigest() == hashes[key], key
        if flavor == "full":
            for src in Path("font_licenses").iterdir():
                if src.is_file():
                    assert archive.read(src.as_posix()) == release_text(src)
        print(path, path.stat().st_size, len(fonts), "approved font binaries")
