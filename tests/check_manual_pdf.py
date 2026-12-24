"""Inspect one release manual, including actual glyphs and the entire appendix."""
from collections import Counter
import sys
import re
from pathlib import Path

import pymupdf as pdf


def compact(page):
    return "".join(page.get_text().split())


with pdf.open(sys.argv[1]) as manual, pdf.open(sys.argv[2]) as showcase:
    start = len(manual) - len(showcase)
    assert start > 2
    assert all(1 <= row[2] <= len(manual) for row in manual.get_toc())
    controls = {0x061C, 0x200E, 0x200F, *range(0x202A, 0x202F), *range(0x2066, 0x206A)}
    faces = Counter()
    missing = Counter()
    for i in range(start):
        page = manual[i]
        for link in page.get_links():
            if 'nameddest' in link:
                assert 0 <= link.get('page', -1) < len(manual), (i + 1, link)
        for span in page.get_texttrace():
            for cp, gid, _, box in span["chars"]:
                assert cp not in controls, (i + 1, 'painted bidi control', hex(cp))
                if gid == 0:
                    missing[i + 1, span["font"], hex(cp)] += 1
                if 0x4e00 <= cp <= 0x9fff:
                    faces[span["font"]] += 1
    print(sys.argv[1], start, "body pages", faces, missing.most_common(5))
    assert not missing, missing.most_common(10)
    if re.match(r"^impe-manual(?:\.pdf|-\d)", Path(sys.argv[1]).name):
        assert "2.0.0" in compact(manual[0])
        assert any("目錄" in compact(manual[i]) for i in range(3))
        assert sum(faces.values()) > 1000
    for i, original in enumerate(showcase):
        embedded = manual[start + i]
        assert (original.rect.width > original.rect.height) == (
            embedded.rect.width > embedded.rect.height), ("orientation", i + 1)
        assert Counter(compact(embedded)) == Counter(compact(original)), (
            "embedded text", i + 1, len(compact(embedded)), len(compact(original)))
        assert len(embedded.get_image_info()) == len(original.get_image_info())
    print(len(showcase), "Showcase pages verified")
