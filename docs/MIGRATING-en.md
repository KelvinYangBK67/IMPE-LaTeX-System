# Moving from IMPE 1.x to 2.0.0

[繁體中文](MIGRATING.md)

If your source uses `impeart`, `impebook`, `impereport` or `impebeamer`,
the standard Writing commands and native LaTeX environments, try it first
with `latexmk -lualatex main.tex` in a clean output directory. With a
standard class, keep `\usepackage{impe}`. Use the same class options and
check the resulting pagination before adjusting dimensions.

## What to change

| Search the source or project settings for | Change in 2.0.0 |
|---|---|
| XeLaTeX, a Python build launcher or a separate XSR rendering pass | Select LuaLaTeX or the LaTeX Workshop recipe **IMPE LuaLaTeX**. Keep Biber and index processing when needed. |
| `nextart`, `nextbook`, `nextreport`, `nextbeamer`, `nextsystem` | Use the corresponding `impe` class or the `impe` package. |
| `impebook_zh` and other Chinese class names with an underscore | Use `\documentclass[lang=zh]{impebook}`, retaining other class options. Layout IDs such as `beamer_zh` remain valid. |
| `nextsystem.local.tex` | Copy your site settings to `impe.local.tex`. Set `\SetCatalogFontRoot{...}` before activating the relevant presets. |
| `\UseLegacyLayout` or a previous layout snapshot | Choose a [class layout](LAYOUTS-en.md) and specify margins with `\geometry` and leading with `\LayoutSetup`. |
| `\KHSstack`, `\KHSstackblock` | Activate `\UseFont{khitan_small}` and use `\KHS{...}` within a paragraph. |
| `\Term` or `\IndexTitle` | Use `\index` and `\printindex[title={...}]` for an index. Use `glossaries-extra` for first-use terminology. |
| `\TableInlineFit`, `\TableLong`, `TableBook*`, `NiceBooktable*` | Enable `tables`. Choose `tabularx` for a target width, `longtable` for page breaks, or `threeparttable` for notes. |
| `OneImage*`, `Panel*`, `ExampleBlock` | Use `figure` with `\includegraphics` or `subfigure`, and `quote` for a block quotation. |
| Direct XeTeX primitives, xeCJK hooks or private XSR providers | Review these individually. Use [Writing Profiles](FONTS-en.md) and [glyph registration](FEATURES-en.md#glyphs) for portable source. |

## Check an actual page

```tex
\documentclass[lang=zh]{impeart}
\UseFont{egyptian,khitan_small}
\begin{document}
漢字與\textit{中文強調}。 \IMPEEgyptianText{𓀀𓐰𓁐} \KHS{𘬁𘬂𘬃}
\end{document}
```

The class Latin face is Libertinus. To retain CMU, put `\UseFont{cmu}`
before other explicit global fonts. Check text widths, running heads, math,
mixed-direction numbers and PDF copy order. Select regional Han forms
explicitly where the same code points occur in multiple languages.

A shared preamble now checks many resources on first use. Include actual
examples of each script and local style. If a font is missing, verify the
root, spelling, and installed files. A glyph-coverage warning means the
file loaded but another face was needed. Review the [Core font list](FONTS-en.md)
and [installation instructions](RELEASE-en.md) before distributing your project.

## Font activation in 2.0
Replace \UseFont{sanskrit}[global] with \UseFont{sanskrit}. Remove
\UseFont{hindi}[local] and use \HI{...} or \Font{hindi}{...} directly.
Shortcuts are available at document start if the name is free. Use the full
command on collision. Resources without a profile or main binding stay local.
