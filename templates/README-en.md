# Starter Templates

[繁體中文](README.md)

The eight starter documents use IMPE 2.0.0's canonical classes and their
default typography and page layouts:

| Directory | Class | Default layout |
| --- | --- | --- |
| `article_en/`, `article_zh/` | `impeart` | A4 article |
| `book_en/`, `book_zh/` | `impebook` | ISO B5 book |
| `report_en/`, `report_zh/` | `impereport` | A4 report |
| `beamer_en/`, `beamer_zh/` | `impebeamer` | Madrid 4:3 slides |

The article examples develop an invented three-witness textual comparison with
an abstract, footnotes, citations, a table and a bibliography. The books
provide continuous three-chapter sample monographs with front and back matter.
The Beamer examples contain eleven Madrid frames (twelve pages with overlays). All source witnesses and sample
bibliographic entries are explicitly fictional.

Copy one directory to start a document. These templates assume IMPE is
installed in TEXMF, so they use no source-checkout paths. Chinese documents
select the canonical class with `lang=zh`. Class options such as `12pt`
can be added when a different size is needed; leaving them out uses IMPE's
language-specific defaults. Use native LaTeX packages and commands for
further customization; see [Layouts](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/blob/main/docs/LAYOUTS-en.md) and
[Fonts and Writing](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/blob/main/docs/FONTS-en.md).

Compile the article templates from their own directories with LuaLaTeX and
Biber, including the supplied sample bibliography:

`lualatex main.tex` → `biber main` → `lualatex main.tex` → `lualatex main.tex`

For book, report or Beamer, run `lualatex main.tex` (repeat until contents and
reference warnings clear, typically two or three passes in total). The repository's
`tests/run_regressions.ps1` compiles all eight templates, including the article
bibliographies, using CI-safe fonts. Replace sample titles, prose and
bibliography entries with your own content.

Alternatively, run `latexmk -lualatex main.tex` in the template directory or select **IMPE LuaLaTeX** in LaTeX Workshop.
