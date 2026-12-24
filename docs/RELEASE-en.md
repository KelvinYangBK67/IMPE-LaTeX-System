# Installing and building IMPE 2.0.0

[繁體中文](RELEASE.md)

## Use an archive

Extract Full or Core to a new directory. Both install the same classes and
Lua modules under `tex/latex/impe` in a user TEXMF tree. Full adds the
[reviewed library](../font_licenses/AUDIT-2.0.0-en.md). Core needs TeX Live
`libertinus-fonts` for the class defaults. For Chinese, follow the
[font setup](FONTS-en.md) or choose a different Chinese family. The eight
[starter projects](../templates/README-en.md) ship in both ZIPs. Manuals ship separately.

On Windows run `install.bat` or `.\install.ps1 -SkipVSCodePrompt`.
On POSIX run `sh ./install.sh`. The default destination is `~/texmf`.
Pass `-TexmfRoot` on Windows or a single positional directory on POSIX to
select another tree. Make sure TeX searches that tree. For a checkout,
run the corresponding installer under `scripts/`. Back up personal settings
and private fonts before upgrading. An installation from source may include
locally acquired fonts that cannot be redistributed.

Check `kpsewhich impeart.cls` and `kpsewhich core/lua/impe-router.lua`.
If a different installation wins, inspect TEXINPUTS and refresh the intended
tree with `mktexlsr`. Compile a starter with `latexmk -lualatex main.tex`.
Use Biber for the article examples. For Thai, install `hyphen-thai`.
On Windows CP1252, if latexmk 4.90 corrupts Unicode paths before launching
TeX, run `lualatex` directly. Precreate any output subdirectories for `\include`.

## VS Code

Select the **IMPE LuaLaTeX** recipe in LaTeX Workshop after running
`.\install.ps1 -ConfigureVSCode`. This optional setup uses PowerShell, backs
up existing settings before changes and selects the new default recipe.
To configure a different settings file, run
`.\configure_vscode.ps1 -Settings path/to/settings.json` from an
extracted archive. A workspace override can take priority over user settings.
Ordinary compilation uses LuaLaTeX. See [migration from 1.x](MIGRATING-en.md).

## Build a local candidate

Use a Windows checkout with TeX Live, Biber, texindy, Python with PyMuPDF,
the [font library](../assets/FONT-LIBRARY-en.md) and the extra faces used by
the Showcase, including fonts outside the redistribution list. Use a fresh
output path. The default release build cleans `dist/`.

```powershell
.\scripts\build_release.ps1 -OutputRoot tmp/candidate -KeepStage -SkipManualReproducibility
python tests/check_release_assets.py tmp/candidate
foreach ($suffix in '', '-en', '-de') {
    python tests/check_manual_pdf.py "tmp/candidate/impe-manual$suffix-2.0.0.pdf" tmp/candidate/impe-showcase-2.0.0.pdf
}
```

For the Showcase, run Biber after the first LuaLaTeX pass. After the second pass the script runs `texindy -L english -C utf8 -M impe-showcase-impe impe-showcase.idx` in the output directory. The third pass includes the index. Check the entries and page links on the last page.

The build validates one Showcase, embeds it in each manual and produces
`IMPE-LaTeX-System-v2.0.0-full.zip` and `IMPE-LaTeX-System-v2.0.0-core.zip`.
The flag above requests a single manual build. Omit it for two independent
builds and a hash comparison. KeepStage retains staging directories and
`.validation` logs. Inspect the PDFs before updating the tracked copies.

Full requires the exact paths and SHA-256 values in the manifest and notices.
A missing file or changed digest requires review. Core carries no font
binaries. Extract each archive into its own directory, install to a fresh
tree and compile outside the checkout. Verify class paths with `-recorder`,
try `tests/default-fonts.tex` with Full and `tests/default-override.tex` with
Core, then run `python tests/check_installed_flow.py` against the selected
installation. Test the Windows and POSIX entry points separately.

Install fonttools alongside PyMuPDF for regression tests. The runner invokes
<code>python tests/prepare_cjk.py</code> to check cmap coverage and create
three identifiable test subsets under tests/build/cjk. Run it before
standalone CJK probes. Local runs use the IMPE Noto TC faces. CI uses the
existing pinned Noto Serif CJK TC file when local fonts are absent. Its
Shanggu catalog paths also point to copies of this reference in the public
fixture only. No test subsets are installed or shipped.

Run `tests/run_regressions.ps1 -SkipRelease -SkipManualBuilds` for runtime
and template coverage when packaging has already built the manuals. CI
uses `-PublicFonts` for portable fixtures. Those fixtures exercise behavior
but cannot certify the release font binaries or reproduce every specimen.
Before publication review the dated changelog heading, package metadata,
PDFs, archive checksums, license records and platform results together.
Building a candidate leaves publication to the maintainer.

## Unicode bidi

Core and Full use the TeX Live packages unibidi-lua and luakeyval.
Install both with <code>tlmgr install unibidi-lua luakeyval</code> and update
with <code>tlmgr update --all</code> if the interface lacks reorder or
resetlines. The tested version is 1.1 (2026-09-18). The runtime checks the
interface capabilities, without imposing a new engine version.

IMPE routes logical nodes before unibidi-lua runs in pre_shaping_filter.
The interface uses the TeX paragraph or box direction when supplied (normally
LTR), falling back to first strong outside isolates when direction is unknown.
Native direction nodes represent explicit embeddings. After resolution IMPE removes remaining
Bidi_Control glyphs before shaping. The interface's controls mode retains
isolates and directional marks in version 1.1. Full removal would also
discard ZWJ and ZWNJ. The interface leaves mirroring to HarfBuzz for harf/plug fonts.
It mirrors other glyphs itself. After normal shaping and line breaking,
resetlines runs in post_linebreak_filter.

The [upstream README](https://mirrors.ctan.org/macros/luatex/generic/unibidi-lua/README.md)
reports both Unicode 18.0 test suites passing. On dependency updates, check
the data version and run upstream l3build check with the matching BidiTest.txt
and BidiCharacterTest.txt in the TeX search path. The IMPE regression suite
checks callback order, mixed paragraphs, control removal and painted glyphs.
These checks alone do not establish end-to-end UAX #9 conformance.
