# ADR 001 • Default text families in IMPE 2.0

Accepted on 2026-12-15 for impeart, impebook, impereport and impebeamer.

| Language | Class defaults | Explicit 1.1.5 selection |
|---|---|---|
| en | Libertinus | `\UseFont{cmu}[global]` |
| zh | Libertinus and Shanggu | `\UseFonts{cmu,shanggu}[global]` |

[Libertinus](https://github.com/alerque/libertinus) supplies serif, sans and
monospaced Latin text. [Shanggu](https://github.com/GuiWonder/Shanggu)
supplies traditional Han forms. The preset also uses Zhuque Fangsong for
italic text. All three records identify SIL OFL 1.1. Under its
[conditions](https://openfontlicense.org/open-font-license-official-text/)
the families can travel with the framework, be embedded in documents and be
used commercially. Include notices and the license with redistributed font
files. This gives portable defaults independent of proprietary system fonts.
Coverage and typographic quality drive this choice independently of LaTeX
and CTeX defaults. The math configuration is unchanged.

The shared class options select the existing global presets. Register the
priority and routes at class load. Defer NFSS defaults to begindocument/before.
An explicit Latin primary clears the queued defaults. Individual fontspec
changes are respected per family. File lookup uses the declared font root,
then kpathsea, with fontspec for system names. CJK instances are opened on
demand. Explicit user bindings retain priority over implicit class bindings.

Full carries eight Libertinus faces and five files in the Shanggu preset.
Core requires TeX Live libertinus-fonts or equivalent files. For Chinese
install the Shanggu faces and Zhuque Fangsong under the configured font root
as listed in font_licenses/approved-public-fonts.txt, or configure an
alternative Chinese family. Missing soft declarations warn and retain the
available family. A Core installation alone cannot supply absent Han glyphs.

After registered CJK sources, automatic fallback probes HaranoAji Mincho
(TeX Live haranoaji) and Noto Serif CJK TC. The replacement can use Japanese
regional forms. Supply an explicit Chinese face where this matters. Missing
glyph diagnostics remain enabled. Fandol is only an explicit user or test
choice. Community concerns are not a legal finding. SIM remains an opt-in
system family and is excluded from distribution.
