"""Assert glyph order, list alignment and paragraph origins in the PDF."""
import sys
from pathlib import Path

import fitz


def rows(page):
    result = {}
    for block in page.get_text("rawdict")["blocks"]:
        for line in block.get("lines", []):
            for span in line["spans"]:
                for char in span["chars"]:
                    x, y = char["origin"]
                    result.setdefault(round(y, 1), []).append((x, char["bbox"][2], char["c"], span["size"]))
    return {y: sorted(chars) for y, chars in result.items()}


def content(chars):
    return "".join(char[2] for char in chars)


def row_for(page_rows, marker):
    hits = [(y, chars) for y, chars in page_rows.items() if marker in content(chars)]
    assert len(hits) == 1, (marker, hits)
    return hits[0]


def marker_chars(page_rows, marker):
    _, chars = row_for(page_rows, marker)
    start = content(chars).index(marker)
    return chars[start : start + len(marker)]


def close(actual, expected):
    assert abs(actual - expected) < 0.6, (actual, expected)


def amiri_words(page, y):
    glyphs = sorted(
        (c[2][0], c[1], c[0])
        for span in page.get_texttrace()
        if "Amiri" in span["font"]
        for c in span["chars"]
        if abs(c[2][1] - y) < 0.15
    )
    words = [[]]
    for _, gid, scalar in glyphs:
        if scalar == 0x60C:
            words.append([])
        elif scalar != 0x20:
            words[-1].append(gid)
    return [sorted(word) for word in words]


def check_list_depth(page):
    page_rows = rows(page)
    left = marker_chars(page_rows, "ListEdge")[0][0]
    paragraph = row_for(page_rows, "ListParagraph")[1][0]
    first_label = row_for(page_rows, "FirstEnum")[1]
    close(paragraph[0], left + 2 * paragraph[3])
    close(first_label[0][0], paragraph[0])
    assert content(first_label).startswith("123."), first_label
    close(row_for(page_rows, "FirstBullet")[1][0][0], paragraph[0])
    for parent, child in (
        ("FirstEnum", "SecondEnum"), ("SecondEnum", "ThirdEnum"),
        ("FirstEnum", "MixedBullet"), ("MixedBullet", "MixedEnum"),
        ("FirstBullet", "SecondBullet"), ("SecondBullet", "ThirdBullet"),
        ("FirstBullet", "MixedNumber"), ("MixedNumber", "MixedDot"),
    ):
        close(row_for(page_rows, child)[1][0][0], marker_chars(page_rows, parent)[0][0])
    for first, wrap in (("FirstEnum", "FirstWrap"), ("ThirdEnum", "WrapEnumThird"),
                        ("MixedEnum", "WrapEnumMixed"), ("ThirdBullet", "WrapBulletThird"),
                        ("MixedDot", "WrapDotMixed")):
        close(marker_chars(page_rows, first)[0][0], marker_chars(page_rows, wrap)[0][0])
    override = row_for(page_rows, "NestedOverride")[1][0][0]
    close(override, marker_chars(page_rows, "MixedBullet")[0][0] + 7 * 72 / 72.27)


path = Path(sys.argv[1])
with fitz.open(path) as pdf:
    check_list_depth(pdf[2])
    page = pdf[0]
    page_rows = rows(page)
    ref = rows(pdf[1])
    left = marker_chars(page_rows, "Baseline")[0][0]
    chinese = marker_chars(page_rows, "中文普通")
    two_em = 2 * chinese[0][3]
    close(chinese[0][0], left + two_em)
    close(marker_chars(page_rows, "中文不縮")[0][0], left)
    math_prefix = [c for c in row_for(page_rows, "數學開頭")[1] if c[2].strip()][:2]
    assert math_prefix[1][0] > math_prefix[0][1] + 2.0, math_prefix
    close(marker_chars(page_rows, "Indent")[0][0], left + two_em)
    close(marker_chars(page_rows, "CustomSpacing")[0][0], left + 13 * 72 / 72.27)
    right = marker_chars(page_rows, "RestoredRTL")[-1][1]
    close(row_for(page_rows, "ArabicLead")[1][-1][1], right)
    close(marker_chars(page_rows, "12.")[0][0], left + two_em)
    close(marker_chars(page_rows, "WrapOne")[-1][1], right)
    assert marker_chars(page_rows, "Mixed")[0][0] > left + 200
    close(marker_chars(page_rows, "NextOne")[0][0], marker_chars(page_rows, "SecondParagraph")[0][0] - two_em)
    close(marker_chars(page_rows, "NestedOne")[0][0], marker_chars(page_rows, "NestedWrap")[0][0])
    close(row_for(page_rows, "NestedOne")[1][0][0], marker_chars(page_rows, "NextOne")[0][0])
    close(marker_chars(page_rows, "BulletOne")[0][0], marker_chars(page_rows, "BulletWrap")[0][0])
    close(row_for(page_rows, "BulletOne")[1][0][0], left + two_em)
    close(row_for(page_rows, "OverrideOne")[1][0][0], left + 7 * 72 / 72.27)
    for marker, number in (("RtlOne", ".1"), ("RtlTwelve", ".12"),
                           ("RtlHundred", ".123"), ("ArabicDigits", ".١٢٣"),
                           ("PersianDigits", ".۱۲۳")):
        _, chars = row_for(page_rows, marker)
        assert "".join(content(chars).split()).endswith(number), content(chars)
    # The PDF Unicode map may encode the logical parenthesis. Compare
    # painted glyphs with the ordinary LTR (a) label in the same document.
    def painted_label(sheet, y):
        return sorted((x, span["font"], gid, chr(cp))
                      for span in sheet.get_texttrace()
                      for cp, gid, (x, baseline), _ in span["chars"]
                      if abs(baseline - y) < 0.15 and chr(cp).strip())

    reference = painted_label(pdf[2], row_for(rows(pdf[2]), "SecondEnum")[0])
    custom = painted_label(page, row_for(page_rows, "CustomLabel")[0])
    assert "".join(c[3] for c in custom[:-5]) == "CustomLabel"
    assert "".join(c[3] for c in custom[-4:-1]) == "123"
    assert reference[0][1:3] != reference[2][1:3]
    assert custom[-5][1:3] == reference[0][1:3] and custom[-1][1:3] == reference[2][1:3]
    close(marker_chars(page_rows, "RtlOne")[-1][1], marker_chars(page_rows, "RtlWrap")[-1][1])
    close(marker_chars(page_rows, "RtlOne")[-1][1], marker_chars(page_rows, "RtlTwelve")[-1][1])
    close(marker_chars(page_rows, "NestedLTR")[0][0], left)
    close(marker_chars(page_rows, "RestoredLTR")[0][0], left)
    assert marker_chars(page_rows, "RestoredRTL")[0][0] > left + 200
    description_y, _ = row_for(page_rows, "DescriptionOne")
    expected = [amiri_words(pdf[1], row_for(ref, marker)[0])[0]
                for marker in ("RefThird", "RefSecond", "RefFirst")]
    assert all(expected) and amiri_words(page, description_y) == expected
    right_labels = [row_for(ref, marker)[1][-1][1]
                    for marker in ("OrdinaryRight", "OverrideBody", "BackRight")]
    left_labels = [row_for(ref, marker)[1][0][0]
                   for marker in ("OrdinaryLeft", "OverrideRight", "BackLeft")]
    for edges in (right_labels, left_labels):
        close(max(edges), min(edges))
    close(marker_chars(ref, "OverrideBody")[0][0], marker_chars(ref, "WrapOverride")[0][0])
    close(marker_chars(ref, "OverrideRight")[-1][1], marker_chars(ref, "WrapRight")[-1][1])

log = path.with_suffix(".log").read_text(encoding="utf-8", errors="replace")
assert r"\endL or \endR problem" not in log
print("IMPE-TEST-DECLARED-BIDI-LISTS-PDF-PASS")
