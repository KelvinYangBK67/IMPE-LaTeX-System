# IMPE LaTeX System

[繁體中文](README-zh.md)

IMPE is a modular LuaLaTeX framework for reusable layouts, font routing,
multilingual typesetting, and optional document features.

**IMPE 2.0.0** uses LuaLaTeX for font routing, Egyptian and Khitan composition and inline graphics. Moving from 1.x? Start with the [migration guide](docs/MIGRATING.md) and [version notes](CHANGELOG.md).

Both editions require [unibidi-lua](https://ctan.org/pkg/unibidi-lua) and luakeyval. Run <code>tlmgr install unibidi-lua luakeyval</code> on minimal installations. See [bidi integration](docs/RELEASE.md#unicode-bidi).

The four classes use Libertinus for Latin text. Chinese mode adds Shanggu
with LXGW WenKai TC emphasis and WenJin fallback. Math settings are unchanged. Put `\UseFont{cmu}`
before other global choices to restore 1.1.5 Latin text. Full bundles the
defaults. For Core install TeX Live libertinus-fonts and, for Chinese,
put Shanggu and [WenKai TC Regular and Medium](https://github.com/lxgw/LxgwWenkaiTC/releases/tag/v1.530)
in shanggu/ and [WenJin Mincho TTF P0/P2/P3](https://github.com/takushun-wu/WenJinMincho/releases/tag/v2.010)
in wenjin/ under the font root. Missing Han characters are reported after
Shanggu and WenJin. A gap in Kai coverage switches the Chinese italic span
to 95% upright, preserving Shanggu bold. Alternatively select
another Chinese family. Use LuaLaTeX or latexmk -lualatex in the editor.

[ADR 001](docs/migration/ADR-001-default-fonts.md)

## Quick Start

Use an IMPE wrapper class when its defaults match the document:

```tex
\documentclass{impeart}

\title{Sample Document}
\author{Author Name}

\UseTemplateSet{
  fonts = {libertinus},
  features = {math,hyperlinks,headers}
}

\begin{document}
\maketitle
\section{Introduction}
Hello, IMPE.
\end{document}
```

The canonical entries are `impe.sty` and the `impeart`, `impebook`,
`impereport` and `impebeamer` classes. For Chinese documents, set the class
option `lang=zh`, for example `\documentclass[lang=zh]{impeart}`.
Use \LayoutSetup and LayoutScope for document-wide and
paragraph-local parameters; see [Layouts](docs/LAYOUTS.md).

## Layout

Book defaults to ISO B5; article and report use distinct A4 layouts;
Beamer defaults to the traditional Madrid 4:3 theme; native `aspectratio=169` selects widescreen. English and Chinese body
typography, running heads, footer numbers and chapter-opening pages are
independently calibrated. Existing public layout API remains available,
but default PDF pagination is not frozen.

Paper classes already load `geometry` and `fancyhdr`; for advanced control
use native `\geometry{...}` and `\fancyhead{...}` after the defaults.
See [Layouts](docs/LAYOUTS.md) and [stability policy](docs/STABILITY.md).

## Writing and font selection

The recommended quick interface for existing registered font presets remains
\UseFont{preset}. For a separate Unicode Writing Profile and font resource,
select a pack explicitly:

```tex
\UseWriting{[shanggu]chinese}
\DeclareWriting{han-note}{[shanggu]chinese}
\begin{document}
\Font{han-note}{漢字}
\Writing{[tiro]devanagari}{संस्कृतम्}
\end{document}
```

The configuration in \DeclareWriting is stored without activating a font;
\Font and \Writing select their fonts only within the supplied text.
CJK missing glyphs use IMPE's 2×2×2 face-priority fallback; non-CJK
automatic missing-glyph substitution is intentionally excluded.
See [Writing API](docs/USEWRITING-1.0.5.md).

Shared preambles can activate multiple presets. IMPE resolves routed faces
at the first matching character and builds local families on first selection.
Include a sample of each script when checking an installation.

## Index

Enable `\UseFeature{index}` and use the native `imakeidx` commands
`\index`, `\makeindex`, and `\printindex`. IMPE's default index
integrates ordinary occurrences with its unique PDF hyperlink targets;
advanced encapsulations, cross-references and named indexes retain their
native interfaces.
See [Feature reference](docs/FEATURES.md#index-native-first).

## Support Matrix

| Area | Support |
| --- | --- |
| Document engine | LuaLaTeX |
| Unicode-range global routing | LuaLaTeX |
| Stack and glyph rendering | Native Lua and PDF resources |
| TeX Live | 2025 locally, 2026 in CI |
| Windows and Linux | CI targets for the public font suite |
| macOS | Best effort; validation relies on local builds |

The [API and compatibility policy](docs/STABILITY.md) defines the 2.x public
contract. The [extension guide](docs/EXTENDING.md) describes the catalog-first
rule for new fonts, scripts, layouts, and features.

## Installation

Use LuaLaTeX with a current TeX Live installation. On POSIX, run
`sh ./install.sh` from an extracted archive. In a checkout, use
`sh scripts/install.sh` or `.\scripts\install.ps1`. The optional
LaTeX Workshop recipe is **IMPE LuaLaTeX**. See the [installation and build guide](docs/RELEASE.md).


Thai line breaking requires the TeX Live package **hyphen-thai**. On Windows with CP1252, latexmk 4.90 may replace Unicode arguments with question marks before launching TeX. Run LuaLaTeX directly in that case. Create the output directory and its chapter subdirectories first.

```powershell
lualatex -no-shell-escape -output-directory="輸出 files" "main 書.tex"
```

For a packaged full or core distribution, extract the archive and run:

```bat
install.bat
```

Run `lualatex main.tex` or `latexmk -lualatex main.tex`. The optional Windows
VS Code settings editor uses Python during configuration only. Choose
`-ConfigureVSCode` or `-SkipVSCodePrompt`.

The installer writes to the user TEXMF tree under `tex/latex/impe/`. The full
archive includes locally available, explicitly approved redistributable fonts; the core archive contains the
runtime. Catalog faces use TeX Live/system lookup after the bundled-file check.
Installed resolvable fonts work directly; configure a
separate library with `impe.local.tex` or `\SetCatalogFontRoot{...}`.

Checkout-local documents may load `package/impe-system.tex` directly:

```tex
\usepackage{import}
\subimport{../../package/}{impe-system.tex}
\UseTemplateSet{...}
```

To uninstall, back up your local settings and private fonts. Remove the IMPE-owned tex/latex/impe directory under the TEXMF root you chose, then refresh that tree with mktexlsr. For an older installation, check scripts/impe for a private builder and virtual environment before removing those components. Keep unrelated TEXMF files.

## Font Resources

Some multilingual manual and Showcase sources require locally configured fonts
for full source reproduction; prebuilt documentation PDFs are available with
GitHub releases. Third-party license records under `font_licenses/` belong to
the source repository and, where applicable, the full distribution.

## Egyptian, Khitan and inline image glyphs

Use `\UseFont{egyptian,khitan_small}` to activate the Lua stack renderers
and `\UseFeature{glyphs}` to enable SVG, PNG, JPEG and PDF assets.
Keep fonts available in the catalog or configure a local font root.

```tex
\documentclass{impeart}
\UseFeature{glyphs}
\UseFont{egyptian}
\IMPEGlyphSetup{breakable=true}
\begin{document}
\IMPEGlyph[images/a.svg]{a}\IMPEGlyph[file=images/b.png,scale=1.1]{b}%
\IMPEGlyph[trim={1pt 0pt 1pt 0pt},raise=1pt]{a}%
\IMPEGlyph[breakable=false]{b}
{\IMPEGlyphSetup{breakable=false}\IMPEGlyph{a}\IMPEGlyph{b}}
\par
𓀀𓐱𓁐𓐰𓅓 / 𓐰𓐱𓀀𓁐𓅓
\end{document}
```

Wrapping defaults to off. Setup follows TeX grouping. A per-use option
controls the boundary with the immediately preceding glyph. Each glyph
remains indivisible. SVG root `role` and `aria-label` and plain-text
`title`/`desc` under `svg`, `g` and `path` stay out of PDF text.
The two Egyptian runs above use EHFC and Polish for the same layout.
Each complete run uses one grammar. See [Fonts](docs/FONTS.md).

## Documentation

- [English manual](manual/en/impe-manual-en.pdf) — reference technical edition
- [Traditional Chinese manual](manual/zh/impe-manual-zh.pdf)
- [German manual](manual/de/impe-manual-de.pdf)
- [Canonical showcase](manual/showcase/impe-showcase.pdf) and
  [source](manual/showcase/impe-showcase.tex)
- [System](docs/SYSTEM.md), [fonts](docs/FONTS.md),
  [layouts](docs/LAYOUTS.md), and [features](docs/FEATURES.md)
- [API stability](docs/STABILITY.md) and [extension guide](docs/EXTENDING.md)

Build every manual with:

```powershell
scripts\build_manual.ps1
```

Use `-Language en`, `-Language de`, or `-Language zh` for one edition.
All three manual directories include a LuaLaTeX `.latexmkrc`.

## Repository Layout

```text
package/          public package and class entries
core/             stable subsystem logic
catalog/          public font, layout, and feature registrations
modules/          concrete layout, font, and feature modules
assets/           local runtime resources; font binaries are untracked
manual/           manual sources, tracked PDFs, and showcase
docs/             subsystem reference documentation
scripts/          build and install tooling
tests/            regression suite
```

## Release Packages

`scripts\build_release.bat` generates:

- `IMPE-LaTeX-System-vX.Y.Z-full.zip`: runtime, Lua modules, and
  the permitted local font library
- `IMPE-LaTeX-System-vX.Y.Z-core.zip`: runtime and Lua modules;
  installed fonts resolve through TeX Live or the system

Versioned standalone manual and Showcase PDFs retain the `impe-` project
prefix. The TeX package/class and TEXMF identifiers remain unchanged.

## Development and Tests

Run the regression suite with locally configured fonts:

```powershell
tests\run_regressions.ps1
```

For CI-safe public font fixtures:

```powershell
tests\run_regressions.ps1 -PublicFonts
```

The suite covers canonical entries, font routing, starter templates,
manual builds, and installation. Release packaging recompiles the Showcase and
all manuals from source and checks reproducibility of the manual PDFs. See the
[release verification guide](docs/RELEASE.md) and
[font-library policy](assets/FONT-LIBRARY.md) for approved binaries.

## Maintainer

YANG Sikai. Use [GitHub Issues](https://github.com/KelvinYangBK67/IMPE-LaTeX-System/issues)
for public contact and support.

## AI-assisted development

Development of IMPE has used AI coding assistants, including OpenAI Codex and
ChatGPT. Project decisions, integration, maintenance and release responsibility
remain with the human maintainer. AI tools are acknowledged as assistance, not
authors.

## License

MIT License. See [LICENSE](LICENSE).
