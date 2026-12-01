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


def check_columns(rows, article):
    _, edge, _ = row_for(rows, "TocEdge")
    left, _, _, em = edge[0]
    # Use the numeric override at the subsection level for the exact origin.
    # The default fullwidth opening parenthesis applies xeCJK optical spacing.
    levels = (
        ["TopShort", "NumericSubsection", "ThirdEntry", "FourthEntry", "FifthEntry"]
        if article else
        ["TopShort", "SecondShort", "NumericSubsection", "FourthEntry", "FifthEntry", "SixthEntry"]
    )
    for level, marker in enumerate(levels):
        _, chars, start = row_for(rows, marker)
        assert start > 0, (marker, chars)
        close(chars[0][0], left + level * em)

    _, override, start = row_for(rows, "UserTocOverride")
    assert content(override[:start]) == "99", override
    close(override[0][0], left + 6 * em)

    _, part, index = row_for(rows, "PartEntry")
    close(part[0][0], left)
    assert index > 0 and part[index][3] > em, part

    for level, following in (("Top", "SecondLong"), ("Second", "NumericSubsection")):
        _, short, start = row_for(rows, level + "Short")
        _, bare, bare_start = row_for(rows, level + "Unnumbered")
        long_y, long, long_start = row_for(rows, level + "Long")
        end_y = row_for(rows, following)[0]
        title_x = short[start][0]
        assert bare_start == 0 and long_start > start, (bare, long)
        close(long[0][0], short[0][0])
        close(bare[bare_start][0], title_x)
        close(long[long_start][0], title_x)
        assert title_x - max(c[1] for c in long[:long_start]) > 0.4 * em, long
        continuations = [chars for y, chars in sorted(rows.items()) if long_y < y < end_y]
        assert continuations, level
        for line in continuations:
            close(line[0][0], title_x)
        assert content(continuations[-1]).endswith(tuple("0123456789")), continuations[-1]
        close(continuations[-1][-1][1], short[-1][1])

    right = row_for(rows, "TopShort")[1][-1][1]
    for marker in levels + ["PartEntry", "SecondUnnumbered", "TopUnnumbered"]:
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
    assert any("PartEntry" in entry[1] and entry[0] == 1 for entry in bookmarks)
    assert any("TopUnnumbered" in entry[1] for entry in bookmarks)


for value in sys.argv[1:]:
    path = Path(value)
    with fitz.open(path) as pdf:
        page = pdf[0]
        rows = page_rows(page)
        check_columns(rows, path.stem.endswith("-article"))
        check_links(pdf, page, rows, path.with_suffix(".aux").read_text(encoding="utf-8"))
    log = path.with_suffix(".log").read_text(encoding="utf-8", errors="replace")
    for diagnostic in ("Contents number widths changed", "undefined references", "Missing character:"):
        assert diagnostic not in log, (path, diagnostic)
    print(f"IMPE-TEST-ZH-CONTENTS-PDF-PASS {path.stem}")
