"""Verify primary documentation paths and executable paired examples."""
from pathlib import Path
import re
import subprocess
from urllib.parse import unquote

root = Path(__file__).resolve().parents[1]
files = subprocess.check_output(['git', 'ls-files', '--cached', '--others',
                                 '--exclude-standard', '*.md'], cwd=root).decode().splitlines()
for name in files:
    path = root / name
    assert not name.endswith('-zh.md'), name
    if name.endswith('-en.md'):
        assert path.with_name(path.name[:-6] + '.md').is_file(), name
    markdown = path.read_text(encoding='utf8')
    for target in re.findall(r'\]\(([^) #]+)', markdown):
        prefix = 'https://github.com/KelvinYangBK67/IMPE-LaTeX-System/blob/main/'
        if target.startswith(prefix):
            assert (root / unquote(target[len(prefix):])).exists(), (name, target)
        if not re.match(r'\w+:', target):
            assert (path.parent / unquote(target)).exists(), (name, target)

writing = (root / 'core/fonts/impe-fonts-usewriting.tex').read_text(encoding='utf8')
catalog = (root / 'catalog/impe-fonts-catalog.tex').read_text(encoding='utf8')
registries = [
    set(re.findall(r'^\s*id\s*=\s*([a-z_]+),', catalog, re.M)),
    set(re.findall(r'^\\__writing_profile:nnn\s*\{([^{}]+)\}', writing, re.M)),
    set(re.findall(r'^\\__writing_alias:nn \{([^{}]+)\}', writing, re.M)),
]
for lang in ('zh', 'en', 'de'):
    folder = root / 'manual' / lang
    stem = 'impe-manual' + ('' if lang == 'zh' else '-' + lang)
    assert (folder / (stem + '.pdf')).is_file()
    text = (folder / (stem + '.tex')).read_text(encoding='utf8')
    assert not re.search(r'-zh\.(md|pdf|tex)', text)
    pairs = re.findall(r'\\begin{ManualPair}\s*\\begin{Verbatim}(.+?)\\end{Verbatim}'
                       r'\s*\\ManualOutput(.+?)\\end{ManualPair}', text, re.S)
    assert len(pairs) == text.count(r'\begin{ManualPair}') > 0
    if lang == 'zh':
        pair_count = len(pairs)
    assert len(pairs) == pair_count, (lang, len(pairs), pair_count)
    appendix = text.split(r'\appendix', 1)[1].replace(r'\_', '_')
    tables = [re.findall(r'^\\texttt\{([^}]+)\}\s*&', table, re.M)
              for table in re.findall(r'\\begin{longtable}(.+?)\\end{longtable}', appendix, re.S)]
    for registry in registries:
        assert any(len(rows) == len(registry) and set(rows) == registry
                   for rows in tables), (lang, 'outdated appendix', len(registry))
    for source, output in pairs:
        assert source.strip() == output.strip(), (lang, source, output)
    assert r'\includepdf' in text and 'impe-showcase.pdf' in text
    for line in text.splitlines():
        depth = 0
        for char in line:
            if char in '\u2066\u2067\u2068':
                depth += 1
            elif char == '\u2069':
                depth -= 1
            assert depth >= 0
        assert depth == 0, (lang, line)
    print(lang, len(pairs), 'matching manual examples')
print(len(files), 'Markdown files checked')
