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
