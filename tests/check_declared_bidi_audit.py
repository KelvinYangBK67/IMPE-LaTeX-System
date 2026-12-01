"""Verify list-label glyph order, counter references and PDF link destinations."""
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
                    x, y = char["origin"]
                    if char["c"].strip():
                        rows[round(y, 1)].append((x, char["c"]))
    return {y: sorted(chars) for y, chars in rows.items()}


def row_text(chars):
    return "".join(char for _, char in chars)


def row_for(rows, marker):
    hits = [(y, chars) for y, chars in rows.items() if marker in row_text(chars)]
    assert len(hits) == 1, (marker, hits)
    return hits[0]


def amiri_glyphs(page, y):
    return [
        (char[2][0], char[1])
        for span in page.get_texttrace()
        if "Amiri" in span["font"]
        for char in span["chars"]
        if abs(char[2][1] - y) < 0.15 and char[0] != 32
    ]


def check_nested_boxes(page):
    rows = page_rows(page)
    first, last = (
        sorted(gid for _, gid in amiri_glyphs(page, row_for(rows, marker)[0]))
        for marker in ("ShapingFirst", "ShapingLast")
    )
    assert first and last and first != last

    for side in ("Left", "Right"):
        outer_y, outer = row_for(rows, side + "BaseOuter")
        outer_text = row_text(outer)
        pivot = outer[outer_text.index("ChildLatin")][0]
        glyphs = amiri_glyphs(page, outer_y)
        assert sorted(gid for x, gid in glyphs if x < pivot) == last, side
        assert sorted(gid for x, gid in glyphs if x > pivot) == first, side

        inner_y, inner = row_for(rows, side + "BaseInner")
        assert sorted(gid for _, gid in amiri_glyphs(page, inner_y)) == first, side
        assert row_text(inner).index("Left") < row_text(inner).index("Right", 4)
        after = row_text(row_for(rows, side + "BaseNext")[1])
        for text, label, body in (
            (outer_text, "ChildLatin", side + "BaseOuter"),
            (row_text(inner), "Left", side + "BaseInner"),
            (after, "PlainLabel", side + "BaseNext"),
        ):
            assert (text.index(label) < text.index(body)) == (side == "Left"), text


DIGITS = {
    "Western": "0123456789",
    "Arabic": "٠١٢٣٤٥٦٧٨٩",
    "Persian": "۰۱۲۳۴۵۶۷۸۹",
}


def check_serials(page):
    rows = page_rows(page)
    for system, digits in DIGITS.items():
        translate = str.maketrans(DIGITS["Western"], digits)
        for suffix, ltr, rtl in (
            ("One", "1.2.", ".2.1"),
            ("Two", "1.2.3.", ".3.2.1"),
            ("Three", "12.34.", ".34.12"),
        ):
            marker = system + suffix
            actual = [row_text(chars) for _, chars in sorted(rows.items())
                      if marker in row_text(chars)]
            assert actual == [ltr.translate(translate) + marker,
                              marker + rtl.translate(translate)], actual

    for side in ("Left", "Right"):
        marker = "Inline" + side
        assert row_text(row_for(rows, marker)[1]) == marker + "123١٢٣۱۲۳"


def check_counter_refs(pdf, aux):
    labels = {
        label: (value, int(page), dest)
        for label, value, page, dest in re.findall(
            r"\\newlabel\{audit:([^}]+)\}\{\{([^}]+)\}\{(\d+)\}\{\}\{([^}]+)\}\{\}\}",
            aux,
        )
    }
    assert len(labels) == len({dest for _, _, dest in labels.values()}) == 12, labels
    destinations = pdf.resolve_names()
    for page_index, side in ((2, "Left"), (3, "Right")):
        page = pdf[page_index]
        rows = page_rows(page)
        links = page.get_links()
        assert len(links) == 6, links
        target_positions = []
        for system, digits in DIGITS.items():
            for suffix, number, item in (("a", digits[1:3], "First"),
                                         ("b", digits[1] + digits[3], "Second")):
                prefix = system + side
                value, page_number, dest = labels[prefix + "-" + suffix]
                assert (value, page_number) == (number, page_index + 1)
                item_marker = prefix + item
                item_y, item_chars = row_for(rows, item_marker)
                expected = number + "." + item_marker if side == "Left" else item_marker + "." + number
                assert row_text(item_chars) == expected, item_chars

                ref_marker = prefix + "Ref" + item
                ref_y, ref_chars = row_for(rows, ref_marker)
                assert row_text(ref_chars) == ref_marker + number, ref_chars
                ref_x = ref_chars[len(ref_marker)][0]
                hit, = [link for link in links if fitz.Point(ref_x, ref_y) in link["from"]]
                assert pdf.xref_get_key(hit["xref"], "A/D") == ("string", dest), hit
                target = destinations[dest]
                assert target["page"] == page_index, target
                target_y = page.rect.height - target["to"][1]
                assert 0 < item_y - target_y < 24, (item_marker, item_y, target_y)
                target_positions.append(target_y)
        assert target_positions == sorted(set(target_positions)), target_positions


path = Path(sys.argv[1])
with fitz.open(path) as pdf:
    assert len(pdf) == 4, len(pdf)
    check_nested_boxes(pdf[0])
    check_serials(pdf[1])
    check_counter_refs(pdf, path.with_suffix(".aux").read_text(encoding="utf-8"))

log = path.with_suffix(".log").read_text(encoding="utf-8", errors="replace")
for diagnostic in (r"\endL or \endR problem", "Missing character:", "undefined references",
                   "destination with the same identifier", "Negative labelwidth"):
    assert diagnostic not in log, diagnostic
print("IMPE-TEST-DECLARED-BIDI-AUDIT-PDF-PASS")
