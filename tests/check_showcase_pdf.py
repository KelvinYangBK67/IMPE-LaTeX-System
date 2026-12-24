"""Validate the complete LuaLaTeX Showcase PDF."""
from pathlib import Path
import re
import sys
import fitz

pdf = Path(sys.argv[1])
log = Path(sys.argv[2]).read_text(encoding='utf-8', errors='replace')
match = re.search(r'Output written on .*?\((\d+) pages', log, re.S)
assert match, 'TeX did not report a complete output'
assert 'fontspec Error' not in log and '! Package' not in log
with fitz.open(pdf) as doc:
    assert len(doc) == int(match[1]), (len(doc), match[1])
    assert 'No file impe-showcase.ind' not in log
    assert 'canonical showcase' in ' '.join(doc[-1].get_text().lower().split()), 'missing index entry'
    index_links = doc[-1].get_links()
    assert index_links and all(0 <= link.get('page', -1) < len(doc)-1 for link in index_links)
    planes = {0x20000: False, 0x30000: False}
    rtl = vertical = False
    for page in doc:
        assert page.get_text().strip(), ('blank page', page.number + 1)
        image = page.get_pixmap(matrix=fitz.Matrix(.5, .5))
        assert image.width > 0 and image.height > 0
        for b in page.get_text('dict')['blocks']:
            for line in b.get('lines', []):
                vertical |= abs(line['dir'][1]) > .9
                for span in line['spans']:
                    rtl |= any(0x590 <= ord(c) <= 0x6ff for c in span['text'])
                    for codepoint in planes:
                        if chr(codepoint) in span['text'] and 'WenJinMinchoP' in span['font']:
                            planes[codepoint] = True
    # A detached variation selector used to paint a .notdef square at
    # the start of a line. The selected variant has a real, nonzero GID.
    painted = [page.get_texttrace() for page in doc]
    traces = [s for spans in painted for s in spans]
    assert not [(s["font"], c[0]) for s in traces for c in s["chars"] if c[1] == 0]
    assert any("MinhNguyen" in s["font"] and c[:2] == (0x25E70, 49432)
               for s in traces for c in s["chars"])
    assert [p.number + 1 for p in doc if p.rect.width > p.rect.height] == [3, 4, 5, 6]
    atlas = [link for link in doc[1].get_links()
             if link.get("nameddest", "").startswith("table.")]
    assert len(atlas) == 1 and atlas[0].get("page") == 2 and atlas[0].get("to"), atlas
    # In the standalone section the rightmost painted glyph of a short
    # final line must reach the text edge. Ignore inline samples above
    # the heading, rotated runs, and combining marks on other baselines.
    def short_lines(prefix, left=82.2, edge=513.1):
        hits = []
        for index, spans in enumerate(painted[6:], start=6):
            lines = []
            for span in spans:
                if not span["font"].startswith(prefix) or span["dir"][0] < .99:
                    continue
                for cp, gid, (x, y), box in span["chars"]:
                    if cp <= 32 or gid <= 0 or x < left-1 or x > edge+1:
                        continue
                    if index == 6 and y < 220:
                        continue
                    row = next((r for r in lines if abs(r[0]-y) < 7), None)
                    if row is None:
                        row = [y, x, x]
                        lines.append(row)
                    row[1] = min(row[1], x)
                    row[2] = max(row[2], box[2])
            hits.extend(r for r in lines if r[1] > left+10 and
                        r[2]-r[1] > 15 and abs(r[2]-edge) < 2)
        return hits

    for face, count in [("NotoNaskhArabic", 2), ("NotoNastaliqUrdu", 1),
                        ("NotoSerifHebrew", 2), ("NotoSansKharoshthi", 1)]:
        assert len(short_lines(face)) >= count, ("RTL right edge", face)
    assert short_lines("EstrangeloEdessa", edge=284.7), "General Syriac"
    assert short_lines("EastSyriacAdiabene", left=310.6), "Eastern Syriac"
    assert short_lines("NotoSerifOldUyghur", edge=284.7), "Horizontal Old Uyghur"
    assert all(planes.values()), planes
    assert rtl and vertical, (rtl, vertical)
    print(f'SHOWCASE-PDF-PASS: {len(doc)} pages rendered, WenJin P2/P3, RTL and rotated text present')
