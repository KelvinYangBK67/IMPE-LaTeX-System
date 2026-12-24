# Lazy font loading in IMPE 2.0.0

[繁體中文](lazy-loading.md)

Windows, 16 December 2026, LuaHBTeX 1.22.0 (TeX Live 2025).
Baseline 24a3593 and the candidate share the absolute assets/fonts root,
installed fonts, engine, job names, input bodies and SyncTeX settings.
[Raw measurements](lazy-loading.jsonl) cover 48 successful invocations.
The initial J generator omitted the class name. Its failed invocation is
excluded and refJ is the corrected baseline. A preliminary Windows path
quoting failure occurred before the measured series.

## Where the work moved

* Registration stores catalog and Writing metadata. The large Unicode block
  index uses a linked expl3 property list for keyed insertion and lookup.
* Activation validates options, ranks defaults and explicit choices, installs
  scoped commands and records Unicode ranges. Logical matrix results remain
  available immediately for Writing introspection. Previously, ten file
  checks and three fontspec families could follow a single local activation.
* A local selector restores its declaration including its original root.
  First use checks just the selected family, with a successful source cache
  keyed by directory and identifier. The cache for NFSS families uses the
  resolved upright identifier and complete options including alternate faces,
  renderer, script, language and features. Subsequent selections reuse the
  family while NFSS owns size, weight and shape. Mono retains serif italic
  fallbacks. Special builders still attach direction and rotation behavior.
* Global routes send the explicit coordinates and separate roots to Lua.
  The first relevant glyph selects a coordinate, preferring the catalog
  file before installed lookup. Only requested candidates enter luaotfload.
  Cache keys include the actual file or name selector, HarfBuzz mode, script
  and scaled size. The router still uses its existing script mapping.
  Arbitrary fontspec keys are handled on the NFSS side. Missing strict
  resources and renderer fonts report errors on use. A missing optional Kai
  participates in the same scope-wide 95% fallback as a coverage miss.
  The existing regional boundaries, IVS handling and late fallback search
  remain in place. The normal paragraph loop still processes direction,
  punctuation and math. Startup probes did not justify bypassing it.
* Only winning Latin globals prepare NFSS options. The class keeps its
  preamble override checks. Secondary class defaults materialize through
  the NFSS family lookup hook on first selection, including direct
  fontfamily calls. Explicit Latin defaults and unicode-math retain the
  normal fontspec setup. fontspec can inspect all shapes of a selected
  family, and winning Latin defaults still check paths up front. Custom
  fontspec defaults should be set before first selection. The hook depends
  on the LaTeX kernel's try@load@fontshape entry point.
* Glyph file reading, SVG parsing, renderer modules and Thai patterns were
  already demand-driven. Small command definitions and packages with
  preamble requirements stay in place. The all-feature cost is visible
  even without extra fonts. No new runtime tools or shell settings.

## Reproduction

From the repository root, put the baseline package, catalog, modules and
core directories under tmp/lazy/base. Use fresh relative output directories.
The driver uses the existing benchmark.py psutil sampler and pdftotext.

```powershell
python tests/benchmark_lazy.py tmp/lazy/ref --runtime tmp/lazy/base
python tests/benchmark_lazy.py tmp/lazy/candidate
python tests/benchmark_lazy.py tmp/lazy/refmk --runtime tmp/lazy/base --mk --only C F
python tests/benchmark_lazy.py tmp/lazy/newmk --mk --only C F
python tests/benchmark_lazy.py tmp/lazy/refpair --runtime tmp/lazy/base --only C F
python tests/benchmark_lazy.py tmp/lazy/newpair --only C F
```

A and B use article alone and with fontspec. C is impeart. D adds 50
DeclareWriting entries. E and F activate 10 and 30 unused presets.
G activates 57 of the 59 catalog IDs. CMU and Sim are alternative global-only
defaults, excluded to hold the Latin and Han configuration fixed. Noto,
Times, Gentium, Charis, Libertinus and MLModern use local mode to preserve
the Latin default and Type 1 package behavior. Platform-specific fonts are
part of this Windows fixture. Activation is not a coverage or availability
test on other machines. H uses all nine feature modules once, omitting
the duplicate bib and header aliases. I combines G and H. J sets lang=zh.
A through J use the same Hello world. paragraph. The styles case repeats
local Noto selections 120 times. Other bodies come from benchmark.py,
including 200 repeated and 100 distinct SVGs and 180 combined paragraphs.

## Direct LuaLaTeX

Each cell reads baseline then candidate. C and F are medians of two fresh
jobs each. Other cases have one observation per version. Wall and sampled
CPU are seconds. Peak is the sampled process tree RSS in MiB at 50 ms
intervals. The sampler can miss short peaks or count shared pages twice.
Sources count distinct filename strings in font.each() at PDF finish,
including non-embedded loaded faces. Aliased paths can affect this proxy.
Engine fonts use the log total as in the earlier startup probes. Raw
instances count only entries exposed by font.each(), which omits some
engine fonts. The text field hashes pdftotext output.

| Case | Wall | CPU | Peak | Sources | Engine fonts | PDF bytes |
|---|---:|---:|---:|---:|---:|---:|
| A | 9.62 → 3.57 | 8.94 → 3.44 | 147.79 → 129.12 | 1 → 1 | 15 → 15 | 3318 → 3318 |
| B | 10.29 → 3.78 | 9.44 → 3.67 | 147.53 → 148.29 | 2 → 2 | 16 → 16 | 3318 → 3318 |
| C | 15.28 → 5.53 | 14.10 → 5.43 | 190.12 → 164.92 | 11 → 7 | 34 → 26 | 3415 → 3403 |
| D | 15.20 → 5.38 | 14.56 → 5.33 | 193.69 → 172.02 | 11 → 7 | 34 → 26 | 3415 → 3403 |
| E | 19.90 → 5.63 | 18.45 → 5.55 | 248.96 → 161.64 | 48 → 7 | 101 → 26 | 3470 → 3403 |
| F | 17.85 → 5.71 | 16.62 → 5.59 | 465.10 → 178.61 | 93 → 7 | 198 → 26 | 3547 → 3403 |
| G | 44.06 → 6.03 | 40.53 → 5.88 | 2223.42 → 180.32 | 162 → 7 | 335 → 26 | 3671 → 3403 |
| H | 24.65 → 12.35 | 22.12 → 12.06 | 223.36 → 209.90 | 11 → 7 | 34 → 26 | 3701 → 3692 |
| I | 45.60 → 12.45 | 43.80 → 12.27 | 2252.70 → 212.64 | 162 → 7 | 335 → 26 | 3959 → 3692 |
| J | 6.89 → 5.69 | 6.75 → 5.62 | 191.78 → 179.36 | 11 → 7 | 34 → 26 | 3416 → 3404 |
| styles | 7.32 → 5.99 | 7.11 → 5.86 | 243.00 → 231.04 | 21 → 17 | 55 → 48 | 52290 → 52286 |
| latin | 7.74 → 6.16 | 7.53 → 5.95 | 200.23 → 186.75 | 11 → 7 | 34 → 26 | 5746 → 5739 |
| han | 8.99 → 6.26 | 8.62 → 6.08 | 264.99 → 227.25 | 12 → 8 | 35 → 27 | 77267 → 77257 |
| mixed | 16.88 → 5.50 | 15.89 → 5.41 | 197.08 → 188.17 | 20 → 9 | 51 → 28 | 21755 → 21739 |
| local | 17.51 → 5.85 | 16.31 → 5.73 | 204.61 → 189.48 | 12 → 8 | 38 → 30 | 11342 → 11331 |
| egypt | 11.18 → 5.51 | 10.61 → 5.41 | 200.68 → 178.39 | 12 → 8 | 38 → 27 | 12742 → 12735 |
| khitan | 7.68 → 5.81 | 7.50 → 5.75 | 192.15 → 207.74 | 12 → 8 | 38 → 30 | 13181 → 13168 |
| repeat | 17.11 → 5.68 | 16.31 → 5.62 | 193.11 → 181.16 | 11 → 7 | 34 → 26 | 3628 → 3621 |
| distinct | 7.99 → 6.04 | 7.03 → 5.84 | 192.39 → 160.16 | 11 → 7 | 34 → 26 | 2890 → 2880 |
| combined | 9.00 → 6.41 | 8.70 → 6.31 | 226.35 → 210.06 | 14 → 10 | 46 → 35 | 39954 → 39937 |

All 20 first valid pairs matched in extracted text and page-by-page
PyMuPDF default 72 dpi pixmap digests. No missing-character messages
occurred in the recorded jobs. These checks cover the sampled documents
and resolution only. Separate targeted checks covered actual face names,
fallback order, late registration, emphasis geometry, override behavior
and vertical line wrapping.

## Fresh latexmk builds

Both versions ran LuaHBTeX once per build. One sample per configuration,
with the same inputs and forced latexmk rebuild.

| Case | Wall s | CPU s | Peak MiB | Engine fonts |
|---|---:|---:|---:|---:|
| C | 7.064 → 5.977 | 6.844 → 5.859 | 244.10 → 225.38 | 34 → 26 |
| F | 11.285 → 6.064 | 10.984 → 5.953 | 515.23 → 233.55 | 198 → 26 |

The host and OS caches were uncontrolled. Even unchanged article took
9.62 and 3.57 seconds across batches, so absolute direct time differences
cannot be attributed solely to IMPE. The adjacent latexmk comparisons
and the within-candidate C–G spread are more useful. In particular all
five cases have identical source and instance counts. H and I also match
each other. In the actual workloads some memory peaks rose, including
Khitan. Additional measurements would be needed to attribute that change.
The Windows runtime regression for 664caa4 completed with exit code 0 using -SkipRelease and -SkipManualBuilds. The installed-flow check runs separately in CI.
