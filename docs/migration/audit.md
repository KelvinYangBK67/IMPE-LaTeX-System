# IMPE 2 migration ledger

## Reference and scope

On 2026-12-14 origin/main, archive/xelatex and peeled v1.1.5 all resolved
to 70b156f07992660b0434455259cdfc3cf37191ba. Archive CTAN
1.1.0-20261019 remains at 591f2d266f69b584d37ef724f883a962710f7619.
vendor/xsr/VERSION was 1.6. Use that commit for differential tests.
The launcher prints a stale 0.2.0 diagnostic. No external XSR changes.

## Contract and migration decisions

Apply docs/STABILITY.md to the declarations and usage sites in
[inventory.md](inventory.md). These are migration decisions, not a pass list.

* Public. Keep impe.sty, impeart, impebook, impereport, impebeamer, lang,
  UseTemplateSet, layout components and configuration, feature and font
  registration, source selection, every catalog preset, UseFont(s),
  UseWriting, DeclareWriting, Font, Writing and the glyph registration,
  setup, logical and description queries. Keep explicit Egyptian and Khitan
  text commands. Keep math font selection including mlmodern.
* Convenience. Keep all catalog shortcuts including generated vertical
  variants with offset, UseLocalFont, UseMainFont, UseGlobalFont, header,
  bib, TablesSetup and column types. A named local declaration remains lazy.
* Retire next* classes and nextsystem, *_zh classes and nextsystem.local.tex.
  Use the matching impe class with [lang=zh] and impe.local.tex.
  Replace UseLegacyLayout and legacy presets with class defaults and
  explicit layout settings. Replace KHSstack and KHSstackblock with KHS
  inside ordinary paragraphs. Replace Term and IndexTitle with native
  index and glossaries-extra. Replace TableInlineFit, TableLong, TableBook*,
  NiceBooktable*, OneImage*, Panel* and ExampleBlock with tabularx,
  longtable, threeparttable, includegraphics, subfigure and quote.
* Private. The engine class tables, fallback cache keys, writing command
  cache, XSR request protocol and raw drawing primitives are implementation
  details. Review third-party providers, custom layout component IDs,
  Graphite settings and direct low-level font declarations before removal.

## Implementation and verification plan

Keep the registry and NFSS selectors. Route before luaotfload shaping with
group-scoped attributes, per-font-size bindings and interval lookup.
Restrict fallback to CJK and preserve all eight coordinates. Check RTL
runs, Thai boundaries, Tibetan punctuation, Indic clusters and vertical
word boxes separately. Compose EHFC or prefix trees and KSS slots from
original runs before shaping. Wrap output with UTF-16BE ActualText.
Share bounded geometry caches and PDF objects. Audit SVG path commands,
transforms, paint, metadata, unsafe resources and limits against vector.py.
PNG, JPEG and PDF need independent clipping and baseline checks.

## Measurement protocol

Run python tests/benchmark.py tmp/ref200 --baseline from the reference
checkout with this driver copied in, then python tests/benchmark.py
tmp/native200 on the candidate. Requires psutil for development. Keep
each output root fresh. Run 0 has empty project outputs, later runs force
latexmk with warm outputs. OS and shared font caches are uncontrolled.
Times in seconds, sizes in bytes. At 50 ms intervals sum simultaneous
process-tree working sets and retain the maximum. Shared pages may count
twice. CPU sums last observed user and system times per process identity.
Short processes and peaks can be missed. Exclude driver logs and sources.
Compare successful, visually equivalent outputs only. Target lower median
wall time and sampled peak on each workload, report regressions separately.

Windows, TeX Live 2025, LuaHBTeX 1.22.0. Installed font root matched all
149 repository resource files byte for byte (499535168 bytes). Local
impe.local.tex points to that installed tree. Verify paths in recorder logs.

## 2026-12-15 continuation on PR 70

Recovered 0262b07 above remote e8deb89 without discarding the manual edits.
The original 43-page Chinese draft mapped title text to Libertinus GID 0.
Extraction alone obscured this. Unnamed global declarations used the same Lua
registry key, so choosing a Latin family could replace the class CJK binding.
Use the declaration identity, preserve the selected Writing coverage and
fail on missing glyphs in the final manual pass. The independent
global-script-isolation fixture passed two passes with title, TOC, NFSS
switches and Mongolian. The manual still needs a clean release rebuild.

Both unchanged declared-bidi PDF checks passed after giving the label and
negative skips the list direction, preserving runs across discretionary
nodes and links, grouping paired numeric labels and separating serial
components. No paragraph alignment override. First CI run 49276132441
failed on the Korean bold path (fixed locally in 0262b07) and the pre-engine
4.90 CP1252 failure. Only the exact exit 10 / corrupted argument signature
is classified as an external warning, while direct compilation stays mandatory.

The shared formula test counted 161 non-space math glyphs in each PDF.
Family, Unicode and size multisets matched. CMR/CMMI/CMSY/CMEX are Type 1
with bold CMBX and CMMIB only where requested. Main size 10.909 bp, scripts
7.970 and 5.978 bp. No change to math selection. Both Han samples used
ShangguSerif-Regular at 10.959 bp, with 43 body lines. The reference
compressed adjacent closing/opening punctuation (6.9 bp versus 11.0 bp
origin distance). Sharing their blank bearings restored 7 pages locally.
The Lua PDF embeds a large TrueType cmap. A small single-use SVG now goes
straight into the page stream with clipping. Reuse promotes it to a form.

Next verify native outline geometry, isolated measurements, latest manuals,
packages and both CI jobs. Historical implementation commits ad3ec66,
9c7fc1e, a9aaca5, b58e869, 5a0674f, bc6ef2f and e8deb89 cover inventory,
grammar, class cleanup, native rendering, bidi, installation and documentation.

## Native geometry and copy checks, 15 December

At d6f8e58, tests/diff_outlines.py compares the deployed Noto glyph origins,
advance widths, baseline and scale in the rendered PDF with the 1.1.5
XSR layout objects. Eight Egyptian and five Khitan cases pass. The maxima
are 0.00007 em and 0.00161 em. A contour rasterization discrepancy for
top-end insertion was resolved by flattening curves and tracing grid edges.
The 11,110 parser and 2,923 Khitan synthetic comparisons cover a different
layer. None of these counts is a claim of exhaustive visual parity.

Mixed stacks mark the first glyph with the original UTF-16BE input and
subsequent components with an empty replacement in the same page coordinate
system. MuPDF and Poppler each returned both occurrences of EHFC, prefix and
filler input. Their surrounding reading order still differs. Distinct slots
that share a HarfBuzz GID now refresh ToUnicode on the PDF font owner even
when heading and text sizes differ. A global-language fixture exercises
title, TOC, mixed sizes, verbatim-style faces and 換行. The old compatibility
mapping produced 行. The same issue affected 目錄 in the manual.

## Recovery checkpoint, round three

Recovered the IVS and link fixes above 80786b7. The downloaded Linux PDF
from run 49461046411 paints ChildLatin between the two correct Amiri runs.
Use paint origins for grouping and retain the glyph, reference and destination
assertions. Local PyMuPDF 1.27 and 2.2 pass the revised audit. The public
manual fixture now uses pinned Noto TC. Fandol missed 32 distinct characters.
The previous local suite passed PDF links through 48/5/34/10 GoTo checks,
then stopped on two untracked Biber recovery files preserved in tmp/recovery217.
The previous release216 built all manuals twice and the Showcase IVS now
selects Minh Nguyen GID 49432. Pending new defaults, license audit, final
measurements, complete regression, rebuild and CI. The ordinary math probe
and the Showcase probe (which also loads the existing MLModern atlas entry)
each match 161 glyphs, sizes and families across the two engines.

## Text policy checkpoint

[ADR 001](ADR-001-default-fonts.md) records the new class choices.
Local override and Chinese style probes passed including .fls absence of
Libertinus cache input under CMU override. HaranoAji to explicit Hei late
registration, both RTL geometry checks and 13 outline cases passed.
Paired measurements are in tmp/{base217,next217}. Next verify the Full
font manifest, sync manuals, rebuild documents and validate installation.

## Packaging checkpoint

Both jobs passed at fc65042 (49505831843). Linux also passed at 70cbce2
(49506817015). A clean staging probe verified all 139 exact paths and
hashes, including eight Libertinus faces from TeX Live. The Full builder
copies approved files only. Both installers preserve bundled notices.
The three manual sources, API pages and class tables now describe ADR 001.
The measured runtime was frozen at 70cbce2. No manual PDFs from the earlier
runs are candidates. Rebuild under tmp/release217 and validate the archives
with tests/check_release_assets.py before copying to dist.

## Isolation and link repair

Cross-platform CI 49507897177 passed. Running with an empty TEXMFHOME
then exposed a stale impereport_zh in tests/hyperlink-anchors.tex.
The Linux artifact showed TeX Live resolving tex/xelatex/impe-framework.
The test now uses the canonical lang=zh report and checks for obsolete
entry points. All 48 internal links and the index geometry passed locally.

The Showcase's atlas label named table.1 before longtable shipped its head,
while the physical anchor had a different generated name. The broken link
landed on the last page. Allocate a unique shared target within the
longtable environment. A three-page test confirms both targets with a
reset table counter. The release checker also follows the actual atlas link
from page 2 to page 3. Regenerate all four PDFs and both archives under
tmp/release218. The benchmark workloads do not enable hyperlinks.

## Candidate assembly, 2026-12-15

Linux and Windows passed run 49512370311 on 64d4d0e including the
longtable check. Final PDF refresh follows that runtime. Reflowed
long manual commands and verified the three body logs for missing glyphs
and overfull boxes. The manuals contain 26 German, 29 English and 28
Chinese body pages plus the same 19-page Showcase. All four tracked
PDFs match their versioned copies byte for byte. The ZIP checks compare
text after applying the writer's LF normalization to source only.
See [distribution measurements](performance.md#distribution-footprint).

Run from a configured Windows checkout with the full audited font root.
Use a fresh output directory for each build.

~~~powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests/run_regressions.ps1 -SkipRelease
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build_release.ps1 -OutputRoot tmp/candidate -KeepStage
python tests/check_release_assets.py tmp/candidate
foreach ($lang in 'de','en','zh') {
    python tests/check_manual_pdf.py "manual/$lang/impe-manual-$lang.pdf" manual/showcase/impe-showcase.pdf
}
~~~

Extract each ZIP separately and run its install.ps1 with -TexmfRoot
pointing to a new TEXMFHOME, -NoRefresh and -SkipVSCodePrompt.
Set TEXINPUTS to .;$env:TEXMFHOME/tex/latex/impe; on Windows.
In external directories compile a minimal impeart and a copy of
tests/default-fonts.tex (Full) or tests/default-override.tex (Core)
with lualatex -no-shell-escape -recorder. Both installations passed.
Checked the installed class path in the recorder and the bundled
Libertinus face in the Full log. With Core selected, python
tests/check_installed_flow.py passed both direct LuaLaTeX and latexmk
Unicode paths and asset refresh locally. CI still checks for the specific
external Windows latexmk code-page failure. Direct compilation is mandatory.

Remaining review covers visual typography, viewer-dependent text order
and the ordinary-document slowdowns. Keep PR 70 in draft.

## 2026-12-16 • Chinese typography and RTL candidate

The previous review baseline 20872e9 passed Linux and Windows run
49513980727. That run remains evidence for the baseline only. This entry
supersedes the previous text fallback policy and distribution counts.
323d0d9 records five upstream font hashes and both tagged licenses.
de6ca48 changes the catalog, pre-shaping router, Core warnings and tests.
See [ADR 001](ADR-001-default-fonts.md), [timing supplement](performance.md)
and [font audit](../../font_licenses/AUDIT-2.0.0.md).

Local checks passed for regular and medium Kai, 95% fallback across line
breaks, mixed scripts, adjacent and nested styles, explicit WenJin, plane
selection, isolated region diagnostics, missing Core fonts and late
registration. The two missing-glyph probes and the Core absence probe
deliberately produce diagnostics. Compare tests/chinese-scale.tex with
tests/chinese-emphasis.tex. A forced local face, separate box or paragraph
is outside the surrounding scope. WenJin has no bold. See the ADR for IVS.

In the Showcase the standalone passages use explicit TRT paragraphs with
zero side skips and final stretch on the physical left. The engine is
unchanged. Check pages 7–8, the horizontal Old Uyghur column on 9 and
Kharoshthi on 11. The checker uses painted right edges, including each
Syriac column. All three manuals passed the body, glyph and 19-page
appendix checks. The final logs reported no overfull boxes or missing
characters. Core and Full installed separately. Full loaded the bundled
Kai faces and WenJin planes. Direct LuaLaTeX and latexmk passed the local
Unicode path and refresh check. Public CI uses pinned substitute faces.
Full local repro builds and final CI are separate acceptance checks.

### Local candidate SHA-256

~~~text
1f2cb14bf4006199a2a76225e190b76dc282d95448079dd92a250742af69fb2d  IMPE-LaTeX-System-v2.0.0-core.zip
88e6d95c86be794818532b0bd762c0b915ff1fa015888f316a1edbf5419c21b9  IMPE-LaTeX-System-v2.0.0-full.zip
26d911e1fd92154eb2693a0fc45bd6a8b666dd245ecf3b10b9f9a955cf83c47a  impe-manual-de-2.0.0.pdf
524623bb129d2c26c7b239c747ed4037ca9c2966df5254b94d2b5e81e28df214  impe-manual-en-2.0.0.pdf
96d7badd7d992ec77334f50a756eaea48e3ec5fde2924abd067f5aeaee5367fb  impe-manual-zh-2.0.0.pdf
c029595f383344bb94dc334b4c8ce397f280031fb6aeacf1486c3a7a7d771aed  impe-showcase-2.0.0.pdf
~~~
