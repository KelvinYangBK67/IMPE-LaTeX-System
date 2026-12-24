"""Run from the checkout with the full font library."""
import os
from pathlib import Path
import subprocess
import fitz

root = Path(__file__).resolve().parents[1]
out = root / 'tests/build/order'
out.mkdir(parents=True, exist_ok=True)
(out / 'impe.local.tex').write_text(r'\SetCatalogFontRoot{assets/fonts}', encoding='ascii')
env = dict(os.environ, TEXINPUTS=f'{out.as_posix()}/;{root.as_posix()}/package//;{root.as_posix()}/;'.replace(';', os.pathsep))
names = dict(S='shanggu', C='chinese_simplified', T='chinese_traditional',
             J='japanese', K='korean')
faces = dict(S='Shanggu', C='SerifSC', T='SerifTC', J='SerifJP', K='SerifKR')
cases = [('tS fC', 'S'), ('fS tC', 'S'), ('fC fS', 'C'), ('tT tS', 'T'),
         ('fSJ', 'S'), ('fJS', 'J'), ('fKS', 'K'), ('fSK', 'S'),
         ('wJ tS', 'J'), ('tS wJ', 'S'), ('wK fT', 'K'), ('fT wK', 'T'),
         ('fS fT fS', 'S'), ('fC fC tT', 'C'), ('wS fC', 'S'), ('fTC', 'T'), ('fCT', 'C'), ('wJ wJ fK', 'J')]
for i, (spec, first) in enumerate(cases):
    pre = [r'\documentclass[lang=zh]{impeart}']
    for api, *keys in spec.split():
        ids = ','.join(names[k] for k in keys)
        pre.append(dict(t=r'\UseTemplateSet{fonts={%s}}', f=r'\UseFont{%s}',
                        w=r'\UseWriting{%s}')[api] % ('[shanggu]chinese' if api=='w' and ids=='shanggu' else ids))
    pre += [r'\UseFont{japanese,korean,chinese_traditional}', r'\begin{document}\pagestyle{empty}',
            r'漢。あ한ㄅ\JP{漢\KR{漢}漢}漢\textbf{漢}\textsf{漢}\texttt{漢}\textit{漢}', r'\end{document}']
    job = out / f'order{i}.tex'
    job.write_text('\n'.join(pre), encoding='utf8')
    subprocess.run(['lualatex', '-halt-on-error', '-interaction=batchmode', '-recorder',
                    f'-output-directory={out}', str(job)], cwd=root, env=env, check=True)
    assert root.as_posix().lower()+'/package/' in job.with_suffix('.fls').read_text(errors='replace').lower().replace('\\','/')
    with fitz.open(job.with_suffix('.pdf')) as doc:
        chars = [(chr(c[0]), s['font']) for s in doc[0].get_texttrace() for c in s['chars'] if c[0]>32]
    print(spec, chars, flush=True)
    han = [f for c,f in chars if c=='漢']
    assert len(han)==9 and all(faces[k] in f for k,f in zip(first+'JKJ'+first*2,han)), spec
    for ch,k in [('。',first),('あ','J'),('한','K')]:
        assert faces[k] in dict(chars)[ch], (spec,ch)
    bopomofo = next((k for k in spec if k in 'ST'), 'T')
    assert faces[bopomofo] in dict(chars)['ㄅ'], spec
    if first=='S':
        assert 'Sans' in han[6] and 'Shanggu' in han[7] and ('Shanggu' if spec.startswith('wS') else 'Kai') in han[8]

# A Japanese profile backed by a Latin-only font cannot supply Han.
# Explicit overlap must let the next Han resource fill the gap.
for label, declaration, sample, expected in [
    ('overlap', r'\UseWriting{[file=lmroman10-regular.otf]japanese}\UseFont{shanggu}', '漢', 'Shanggu'),
    ('sanskrit', r'\UseFont{sanskrit,hindi}', 'अ', 'Tiro'),
    ('hindi', r'\UseFont{hindi,sanskrit}', 'अ', 'NotoSerifDevanagari'),
    ('writing-first', r'\UseWriting{[tiro]devanagari}\UseFont{hindi}', 'अ', 'Tiro'),
    ('writing-second', r'\UseFont{hindi}\UseWriting{[tiro]devanagari}', 'अ', 'NotoSerifDevanagari'),
    ('nom', r'\UseFont{vietnamese_hannom,shanggu}', '漢', 'MinhNguyen'),
]:
    job = out / (label + '.tex')
    job.write_text(r'\documentclass[lang=zh]{impeart}' + declaration +
                   r'\begin{document}\pagestyle{empty}' + sample + r'\end{document}', encoding='utf8')
    subprocess.run(['lualatex', '-halt-on-error', '-interaction=batchmode',
                    f'-output-directory={out}', str(job)], cwd=root, env=env, check=True)
    with fitz.open(job.with_suffix('.pdf')) as doc:
        actual = [s['font'] for s in doc[0].get_texttrace() for c in s['chars'] if c[0]==ord(sample)]
    assert len(actual)==1 and expected in actual[0], (label, actual)
    print(label, actual, flush=True)
