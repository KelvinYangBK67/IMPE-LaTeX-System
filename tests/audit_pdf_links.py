"""Audit all resolvable internal GoTo links, independent of their source package.

This is an output-integrity check, not proof that a link points to the
semantic target the author intended. Feature-specific PDF coordinate tests
(e.g. check_index_links.py) provide that stronger guarantee.
"""
import math
import re
import sys
from pathlib import Path

import fitz


def check_headings(doc, path):
    toc = path.with_suffix(".toc").read_text(encoding="utf-8")
    aux = path.with_suffix(".aux").read_text(encoding="utf-8")
    writes = "\n".join(line for line in aux.splitlines() if line.startswith(r"\@writefile{toc}"))
    bookmarks = [title for _, title, _ in doc.get_toc()]
    page, = [p for p in doc if "ManualPreface" in p.get_text()]
    for data in (toc, writes, page.get_text(), "\n".join(bookmarks)):
        assert "Hidden" not in data and data.count("Preface") == 1, data
        for marker in ("FrontEntry", "ManualPreface", "ManualSection", "BackEntry"):
            assert data.count(marker) == 1, (marker, data)
    for title in ("FrontEntry", "BackEntry"):
        assert re.search(r"\\contentsline\s*\{chapter\}\{" + title + r"\}", toc)
    assert re.search(r"\\contentsline\s*\{chapter\}\{\\numberline\s*\{第一章\}", toc)
    assert "{目錄}" not in toc and "目錄" not in bookmarks
    names = re.findall(r"\\contentsline .*?\{([^{}]+)\}%$", toc, re.M)
    assert len(names) == len(set(names)) == len(bookmarks)
    assert set(names) <= doc.resolve_names().keys()


for path in sys.argv[1:]:
    doc = fitz.open(path)
    internal = 0
    for page in doc:
        for link in page.get_links():
            target_page = link.get("page", -1)
            # PyMuPDF can expose named internal destinations under a non-GoTo
            # link kind after resolution; a valid target page is the criterion.
            if not isinstance(target_page, int) or target_page < 0:
                continue
            internal += 1
            assert target_page < len(doc), (path, page.number, link)
            point = link.get("to")
            assert point is not None and math.isfinite(point.x) and math.isfinite(point.y), (
                path, page.number, link
            )
    if path.endswith("hyperlink-anchors.pdf"):
        assert internal > 0, f"{path}: no internal links were checked"
        check_headings(doc, Path(path))
    if path.endswith("feature-api-compat.pdf"):
        assert "manual.custom.target" in doc.resolve_names()
        heading, = doc[0].search_for("Native interfaces")
        assert not any(heading.intersects(link["from"]) for link in doc[0].get_links())
    if path.endswith("hyperlink-footnote-compat.pdf"):
        assert internal >= 6, f"{path}: too few internal footnote links ({internal})"
    print(f"IMPE-TEST-PDF-LINK-AUDIT-PASS: {path}: {internal} internal GoTo links")
