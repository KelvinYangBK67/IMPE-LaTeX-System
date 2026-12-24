# ADR 001 • Default text families in IMPE 2.0

[繁體中文](ADR-001-default-fonts.md)

Accepted on 2026-12-15 for impeart, impebook, impereport and impebeamer.

| Language | Class defaults | Explicit 1.1.5 selection |
|---|---|---|
| en | Libertinus | `\UseFont{cmu}` |
| zh | Libertinus and Shanggu | `\UseFont{cmu,shanggu}` |

[Libertinus](https://github.com/alerque/libertinus) supplies serif, sans and
monospaced Latin text. [Shanggu](https://github.com/GuiWonder/Shanggu)
supplies traditional Han forms. WenKai TC and WenJin extend these defaults.
All four records identify SIL OFL 1.1. Under its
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

## Revision of 2026-12-16

Prefer redistributable OFL families and inherited Chinese forms. Shanggu
and WenJin share the Noto / Source Han design base. WenJin sometimes uses
mainland forms. We accept these for rare characters because we have no
comparable open alternative combining the desired forms, coverage and style.
The default order is Shanggu, the appropriate WenJin plane, then a diagnostic.
Installed Japanese, Korean, Fandol and Noto faces do not enter this chain.
Explicit declarations and user planes remain available. HaranoAji is confined
to the existing Tangut punctuation policy. SIM stays opt-in and unbundled.

Full carries eight Libertinus faces, four Shanggu faces, WenKai TC v1.530
Regular (400) and Medium (500), and WenJin Mincho v2.010 P0/P2/P3 Regular.
Keep Zhuque for explicit italic=zhuque. For Core install TeX Live
libertinus-fonts and follow [the font setup](../FONTS-en.md). Missing Kai
files trigger a warning and reduced upright. A missing Shanggu family
requires installation or a different Chinese declaration.

WenKai TC follows traditional forms and supplies a distinct calligraphic
emphasis. A local attribute distinguishes adjacent italic selections.
Before shaping and line breaking, scan each affected list once by binding,
style and scope. Spaces, punctuation, Latin text and line breaks do not
split that decision. Nested weights get separate decisions. Math and forced
local fonts retain their own selection. Independent paragraphs and boxes
cannot share a decision. A variation selector is kept with its base and
conservatively requests upright text. The actual IVS requires font support.

Compare tests/chinese-scale.tex. At 90% the reduction is conspicuous next
to full-size Han. At 95% the height is closer while the size difference
remains visible. Use 0.95 in the router without moving the baseline or
changing paragraph leading. Keep Shanggu Bold for bold italic fallback.
WenJin supplies Regular only. No synthetic weight or modified font is used.
