"""Check inline styles, native Beamer overlays and section counters."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import subprocess
import fitz

root = Path(__file__).resolve().parents[1]
out = root / 'tests/build/math'
out.mkdir(parents=True, exist_ok=True)
names = 'theorem lemma proposition corollary definition example remark'.split()


def check(case):
    cls, option = case
    slides = cls == 'beamer'
    source = (r'\documentclass{report}\usepackage{impe}' if cls == 'report'
              else rf'\documentclass[{option}]{{impe{cls}}}') + '\n'
    if option == 'custom':
        source = source.replace('[custom]', '')
        source += (r'\newtheorem{proposition}{Custom}' if slides
                   else r'\newenvironment{theorem}{Custom}{ }')
    source += (r'\UseTemplateSet{features={math}}' if option == 'lang=zh' else r'\UseFeature{math}')
    disabled = option in ('noamsthm', 'notheorems')
    if disabled:
        source += r'\ifdefined\theorem\errmessage{unexpected theorem}\fi'
        if option == 'noamsthm':
            source += r'\ifdefined\theoremstyle\errmessage{unexpected amsthm}\fi'
    source += r'\begin{document}\section{Test}' + '\n'
    if slides:
        source += r'\begin{frame}\begin{block}{Block}Inline $x=x$\end{block}\[x=x\]\end{frame}' + '\n'
    if not disabled:
        for i, name in enumerate(names):
            if slides:
                source += '\\begin{frame}\n'
            overlay = '<2->' if slides and not i else ''
            source += rf'\begin{{{name}}}{overlay}Sample{i} $x=x$\end{{{name}}}' + '\n'
            if slides:
                source += '\\end{frame}\n'
    path = out / (cls + option.replace('=', '-') + '.tex')
    if option == 'minimal':
        source = (root / 'tests/beamer-math.tex').read_text()
    else:
        source += r'\end{document}'
    path.write_text(source, encoding='utf8')
    subprocess.run(['lualatex', '-no-shell-escape', '-interaction=nonstopmode',
                    '-halt-on-error', path.name], cwd=out, check=True, stdout=subprocess.DEVNULL)
    log = path.with_suffix('.log').read_text(encoding='utf8', errors='replace')
    assert 'Missing character:' not in log and 'Overfull' not in log, path
    with fitz.open(path.with_suffix('.pdf')) as pdf:
        pages = [p.get_text() for p in pdf]
        body = ''.join(pages)
        assert 'x' in body
        if option == 'minimal':
            return
        if slides:
            assert 'Block' in body
        if not disabled:
            assert all(f'Sample{i}' in body for i in range(7)), pages
            if slides:
                assert 'Sample0' not in pages[1] and 'Sample0' in pages[2]
                assert ('定理' if option == 'lang=zh' else 'Theorem') in pages[2], pages
                if option == 'custom':
                    assert 'Custom' in pages[4], pages
                if option == 'lang=zh':
                    assert all(label in body for label in ('引理', '命題', '推論', '定義', '例', '註'))
            elif option:
                assert 'Custom' in body
            else:
                assert all(f'1.{i}' in body for i in range(1, 8)), body


def inline(case):
    name, preamble, expected = case
    checks = r"\CheckInline" + expected + r"\CheckSwitches $\frac12$"
    if name == "ying":
        checks = r"\begin{frame}" + checks + r"\end{frame}"
    elif name == "manual":
        # ManualOutput uses an lrbox containing a minipage.
        checks = (r"\newsavebox{\Panel}\begin{lrbox}{\Panel}\begin{minipage}{.5\linewidth}"
                  r"\CheckInline\displaystyle 阿拉伯文中，「一半」可以說 نِصْفٌ，例如 $\frac{1}{2}$。"
                  r"\end{minipage}\end{lrbox}\usebox{\Panel}\par " + checks)
    source = preamble + r"""
\input{tests/fixtures/inline-math.tex}
\begin{document}
""" + checks + "\n" + r"\end{document}"
    path = out / f"inline-{name}.tex"
    path.write_text(source, encoding="utf8")
    result = subprocess.run(["lualatex", "-no-shell-escape", "-interaction=nonstopmode",
                             "-halt-on-error", path.name], cwd=out, stdout=subprocess.PIPE)
    assert result.returncode == 0, (name, result.stdout[-1200:])
    log = path.with_suffix(".log").read_text(encoding="utf8", errors="replace")
    assert "IMPE-INLINE-STYLE-PASS" in log


with ThreadPoolExecutor(3) as pool:
    list(pool.map(inline, [
        ("manual", r"\documentclass[lang=zh]{impeart}\UseFont{arabic}"
                   r"\UseFeature{hyperlinks,tables}\usepackage{amsmath}", r"\displaystyle"),
        ("legacy", r"\documentclass{impebook}\UseFeature{math}", r"\displaystyle"),
        ("unicode", r"\documentclass{report}\usepackage{impe}\UseMathFont{libertinus}\UseFeature{math}", r"\displaystyle"),
        ("early", r"\documentclass{impeart}\SetInlineMathStyle{text}\UseMathFont{libertinus}"
                  r"\UseFeature{tables,math}", r"\textstyle"),
        ("ying", r"\documentclass[lang=zh]{impebeamer}", r"\displaystyle"),
    ]))
    list(pool.map(check, [('beamer', o) for o in ('minimal', '', 'lang=zh', 'notheorems', 'noamsthm', 'custom')]
                  + [(c, '') for c in ('art', 'book', 'report')] + [('art', 'custom')]))

print("IMPE-MATH-PDF-PASS")
