"""Verify painted punctuation positions and control widths, including boxes."""
import os
import subprocess
from pathlib import Path
import fitz

root = Path(__file__).resolve().parents[1]
out = root / 'tests/build/controls'
out.mkdir(parents=True, exist_ok=True)
env = dict(os.environ, TEXINPUTS=os.pathsep.join(
    [str(root/'tests/xsr-fixtures'), str(root/'package'), str(root), '']).replace('\\', '/'))
quote = 'الكتاب خير جليس، والعلم نور.'
controls = '\u200e\u200f\u061c\u202a\u202b\u202c\u202d\u202e\u2066\u2067\u2068\u2069'
for slide in (False, True):
    job = out / ('slides.tex' if slide else 'article.tex')
    lines = [r'\documentclass[lang=zh]{%s}' % ('impebeamer' if slide else 'impeart'),
             r'\UseFont{arabic,hebrew}', r'\begin{document}',
             r'\begin{frame}' if slide else r'\pagestyle{empty}']
    for i, text in enumerate([quote, quote+'\u200f', '\u2067'+quote+'\u2069']):
        lines.append(r'\noindent %s「%s」。\par' % ('甲乙丙'[i], text))
    for sample in ['\u200e', '\u200f', '\u061c', '\u202a\u202c', '\u202b\u202c',
                   '\u202d\u202c', '\u202e\u202c', '\u2066\u2069', '\u2067\u2069', '\u2068\u2069']:
        lines.append(r'\setbox0=\hbox{%s}\ifdim\wd0=0pt\else\errmessage{Control width}\fi' % sample)
        lines.append(r'\setbox0=\hbox{甲乙}\setbox1=\hbox{甲%s乙}' % sample)
        lines.append(r'\ifdim\wd0=\wd1\else\errmessage{Control changed Han spacing}\fi')
    lines += [r'\fbox{\begin{minipage}{9em}⁧العربية: ⁦ABC 1,234.56⁩!⁩ English (⁨שלום?⁩) ⁧\AR{نور}⁩\end{minipage}}',
              r'\begin{tabular}{l} A ⁧שלום!⁩ B\\ C ⁧نور.⁩ D\end{tabular}',
              '‪ABC‬ ‫אב‬ ‭ABC‬ ‮XYZ‬', r'\end{frame}' if slide else '', r'\end{document}']
    job.write_text('\n'.join(lines), encoding='utf8')
    subprocess.run(['lualatex', '-interaction=batchmode', '-halt-on-error', f'-output-directory={out}',
                    str(job)], cwd=root, env=env, check=True)
    assert 'Missing character:' not in job.with_suffix('.log').read_text(errors='replace')
    with fitz.open(job.with_suffix('.pdf')) as doc:
        chars = [(chr(cp), *xy) for s in doc[0].get_texttrace() for cp,_,xy,_ in s['chars']]
        assert not any(c in controls for c,_,_ in chars)
        for label in '甲乙丙':
            y = next(y for c,x,y in chars if c==label)
            row = [(c,x) for c,x,v in chars if abs(v-y)<1]
            dot = next(x for c,x in row if c=='.')
            arabic = [x for c,x in row if '\u0600'<=c<='\u06ff']
            print(job.stem, label, min(arabic), dot, max(arabic))
            assert dot > max(arabic) if label=='甲' else dot < min(arabic)
