"""Check final starter artifacts, independently of exact line and page breaks."""
import re
import sys
import unicodedata
from pathlib import Path

import fitz


def compact(text):
    return re.sub(r'\s+|-', '', unicodedata.normalize('NFKC', text))


template, path = sys.argv[1], Path(sys.argv[2])
kind, lang = template.split('_')
root = Path(__file__).resolve().parents[1]
source = (root / 'templates' / template / 'main.tex').read_text(encoding='utf8')
expected = {'book': (176, 250), 'beamer': (160, 90)}.get(kind, (210, 297))
log = path.with_suffix('.log').read_text(encoding='utf8', errors='replace')
for problem in ('Missing character:', 'undefined references', 'undefined citations',
                'Empty bibliography', 'IMPE-FONT-MISSING', 'Rerun to get',
                'no usable face', 'cannot load WenJin', 'in Shanggu and WenJin',
                'Rerun to align', 'Please (re)run Biber', 'duplicate destination'):
    assert problem not in log, (template, problem)
for width in re.findall(r'Overfull \\[hv]box \(([\d.]+)pt', log):
    assert float(width) < 5, (template, width)
inputs = path.with_suffix('.fls').read_text(encoding='utf8', errors='replace').splitlines()
base = Path(sys.argv[3]) if len(sys.argv) > 3 else root
for entry in ('impe.sty', 'impe-system-core.tex', 'impe.local.tex',
              re.search(r'\\documentclass.*?\{(\w+)\}', source)[1] + '.cls'):
    files = [Path(x[6:]) for x in inputs if x.startswith('INPUT ') and Path(x[6:]).name == entry]
    assert files and all(f.resolve().is_relative_to(base.resolve()) for f in files), (entry, files)

with fitz.open(path) as pdf:
    assert pdf.is_pdf and len(pdf) > 0
    for page in pdf:
        assert all(abs(n - mm * 72 / 25.4) < 2 for n, mm in
                   zip((page.rect.width, page.rect.height), expected)), (template, page.number)
        for word in page.get_text('words'):
            assert word[0] >= -1 and word[1] >= -1 and word[2] <= page.rect.width + 1 and word[3] <= page.rect.height + 1, word
    pages = [compact(page.get_text()) for page in pdf]
    body = ''.join(pages)
    for field in ('title', 'subtitle'):
        value = compact(re.search(r'\\' + field + r'(?:\[[^\]]*\])?\{([^}]+)\}', source)[1])
        assert value in pages[0] and value in compact(pdf.metadata['title']), (template, value)
    if r'\UseSubtitleStyle{dash}' in source:
        assert '——' in pages[0]
    elif r'\UseSubtitleStyle{colon}' in source:
        assert ':' in pages[0]
    assert '??' not in body and '\ufffd' not in body
    for title in re.findall(r'\\(?:chapter|section)\*?\{([^}]+)\}', source):
        assert compact(title) in body, (template, title)
    if kind == 'beamer':
        frames = source.count(r'\begin{frame}')
        assert frames >= 10 and len(pdf) == frames + 1 and all(pages)
        # A deferred NFSS family once reused the 6pt footer for slide text.
        spans = [s for b in pdf[2].get_text('dict')['blocks']
                 for line in b.get('lines', []) for s in line['spans']]
        assert all(s['size'] > 8 for s in spans if len(s['text']) > 6 and
                   pdf[2].rect.height * .05 < s['bbox'][3] < pdf[2].rect.height * .9), spans
        theorem = '定理' if lang == 'zh' else 'Theorem'
        steps = [p for p in pages if theorem in p and 'm=n' in p]
        assert len(steps) == 2 and len(steps[1]) > len(steps[0]), steps
        assert all(compact(t) in pages[1] for t in re.findall(r'\\section\{([^}]+)\}', source))
    elif kind == 'article':
        assert 'ExamplePress' in body and path.with_suffix('.bbl').stat().st_size
        assert len(pdf) >= 2 and all(pages)
    else:
        chapters = re.findall(r'\\chapter\{([^}]+)\}', source)
        assert len(chapters) >= 3 and all(body.count(compact(c)) >= 2 for c in chapters)
        toc = path.with_suffix('.toc').read_text(encoding='utf8')
        assert len(re.findall(r'\\contentsline\s*\{chapter\}', toc)) >= len(chapters)
        assert ('第一章' if lang == 'zh' else 'Chapter1') in body
        assert any(p.endswith('1') for p in pages[1:]) and any('2' in p for p in pages[1:])
        if kind == 'report':
            assert all(pages) and len(pdf) >= 6
        else:
            assert not pages[1] and pages[2]
    print(f'IMPE-STARTER-PDF-PASS {template} ({len(pdf)} pages)')
