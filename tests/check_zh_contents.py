"""Verify Chinese TOC geometry, numbering, links and bookmarks in the PDF."""
import re
import sys
from collections import defaultdict
from pathlib import Path

import fitz


def page_rows(page):
    rows = defaultdict(list)
    for block in page.get_text("rawdict")["blocks"]:
        for line in block.get("lines", []):
            for span in line["spans"]:
                for char in span["chars"]:
                    if char["c"].strip():
                        x, y = char["origin"]
                        rows[round(y, 1)].append((x, char["bbox"][2], char["c"], span["size"]))
    return {y: sorted(chars) for y, chars in rows.items()}


def content(chars):
    return "".join(char[2] for char in chars)


def row_for(rows, marker):
    hits = [(y, chars) for y, chars in rows.items() if marker in content(chars)]
    assert len(hits) == 1, (marker, hits)
    y, chars = hits[0]
    return y, chars, content(chars).index(marker)


def close(actual, expected):
    assert abs(actual - expected) < 0.6, (actual, expected)


def check_columns(rows, article, linked):
    _, edge, _ = row_for(rows, "TocEdge")
    left, _, _, em = edge[0]
    sub = left + (1 if article else 2) * em

    def numbered(marker, origin, widest=True):
        _, chars, start = row_for(rows, marker)
        assert start > 0, (marker, chars)
        # Compare origins and advances, not the ink edges of fullwidth brackets.
        close(chars[0][0], origin)
        title = chars[start][0]
        if widest:
            close(title - chars[start - 1][1], 0.8 * em)
        else:
            assert title - chars[start - 1][1] >= 0.8 * em - 0.6
        return title

    for level, prefix in enumerate(("Top", "Second")):
        origin = left + level * em
        title = numbered(prefix + "Long", origin)
        close(numbered(prefix + "Short", origin, False), title)
        _, bare, index = row_for(rows, prefix + "Unnumbered")
        assert index == 0
        close(bare[0][0], origin)

    sub_title = numbered("NumericSubsection", sub, False)
    close(sub_title, numbered("SecondLong" if article else "ThirdEntry", sub))
    deeper = (["ThirdEntry", "FourthEntry", "FifthEntry"] if article else
              ["FourthEntry", "FifthEntry", "SixthEntry"])
    third_title = numbered(deeper[0], sub_title, not linked)
    if linked:
        close(numbered("WideThird", sub_title), third_title)
    for step, marker in enumerate(deeper[1:], 1):
        numbered(marker, sub_title + step * em)
    for marker, origin in (("DepthBare", sub), ("ManualBare", sub), ("ThirdBare", sub_title)):
        close(row_for(rows, marker)[1][0][0], origin)

    _, override, start = row_for(rows, "UserTocOverride")
    assert content(override[:start]) == "99", override
    close(override[0][0], left + 6 * em)
    _, part, index = row_for(rows, "PartEntry")
    close(part[0][0], left)
    assert index > 0 and part[index][3] > em, part

    right = row_for(rows, "TopShort")[1][-1][1]
    for marker, following in (("TopLong", "SecondLong"), ("SecondLong", "NumericSubsection"),
                              ("SecondUnnumbered", "TopUnnumbered")):
        y, chars, start = row_for(rows, marker)
        end_y = row_for(rows, following)[0]
        lines = [line for pos, line in sorted(rows.items()) if y < pos < end_y]
        assert lines, marker
        for line in lines:
            close(line[0][0], chars[start][0])
        assert content(lines[-1])[-1].isdigit(), marker
        close(lines[-1][-1][1], right)

    for marker in deeper + ["TopShort", "SecondShort", "NumericSubsection", "PartEntry",
                            "TopUnnumbered", "DepthBare", "ThirdBare", "ManualBare"]:
        _, chars, start = row_for(rows, marker)
        assert chars[-1][2].isdigit(), (marker, chars)
        close(chars[-1][1], right)
        if marker != "PartEntry":
            assert content(chars)[start + len(marker):].count(".") >= 2, marker


def check_links(pdf, page, rows, aux):
    links = page.get_links()
    bookmarks = pdf.get_toc()
    destinations = pdf.resolve_names()
    labels = {
        label: (int(page_number), dest)
        for label, page_number, dest in re.findall(
            r"\\newlabel\{([\w-]+)\}\{\{[^}]+\}\{(\d+)\}\{[^}]+\}\{([^}]+)\}", aux)
    }
    for marker, label in (("TopLong", "top-long"), ("SecondLong", "second-long")):
        expected_page, dest = labels[label]
        y, chars, index = row_for(rows, marker)
        point = fitz.Point(chars[index][0] + 1, y)
        link, = [link for link in links if point in link["from"]]
        assert pdf.xref_get_key(link["xref"], "A/D") == ("string", dest), link
        assert destinations[dest]["page"] == expected_page - 1
        entry, = [entry for entry in bookmarks if marker in entry[1]]
        assert entry[2] == expected_page, entry
        # The body heading links back to this TOC line, not just the TOC page.
        body = pdf[expected_page - 1]
        rect = body.search_for(marker)[-1]
        # Named destinations use PDF's bottom-left origin.
        assert any(link.get("page") == 0 and rect.intersects(link["from"])
                   and 0 < y - (page.rect.height - link["to"].y) < 2 * chars[index][3]
                   for link in body.get_links()), marker
    assert any("PartEntry" in entry[1] and entry[0] == 1 for entry in bookmarks)
    for marker in ("TopUnnumbered", "SecondUnnumbered"):
        assert sum(marker in entry[1] for entry in bookmarks) == 1
    assert not any("Hidden" in title or title == "目录" for _, title, _ in bookmarks)


for value in sys.argv[1:]:
    path = Path(value)
    toc = path.with_suffix(".toc").read_text(encoding="utf-8")
    aux = path.with_suffix(".aux").read_text(encoding="utf-8")
    linked = not path.stem.endswith("-plain")
    with fitz.open(path) as pdf:
        page = pdf[0]
        rows = page_rows(page)
        entries = "".join(content(line) for line in rows.values())
        for data in (toc, aux, entries):
            assert "Hidden" not in data
            for marker in ("TopUnnumbered", "SecondUnnumbered"):
                assert data.count(marker) == 1, (path, marker)
        assert "{目录}" not in toc and sum(content(line) == "目录" for line in rows.values()) == 1
        check_columns(rows, "-article" in path.stem, linked)
        if linked:
            check_links(pdf, page, rows, aux)
        else:
            assert not page.get_links() and not pdf.get_toc()
    log = path.with_suffix(".log").read_text(encoding="utf-8", errors="replace")
    for diagnostic in ("Contents number widths changed", "undefined references", "Missing character:",
                       "Overfull", "unreferenced destination", "duplicate destination"):
        assert diagnostic not in log, (path, diagnostic)
    print(f"IMPE-TEST-ZH-CONTENTS-PDF-PASS {path.stem}")
