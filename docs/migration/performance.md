# Windows measurements • 15 December 2026

Same machine and TeX Live 2025, v1.1.5 (70b156f) then the 2.0 runtime
at 70cbce2 for each workload. The later packaging changes do not enter
these source builds. Each pair uses the same absolute font root.
All 60 measured runs finished successfully. Raw samples are
[reference](reference-final.jsonl), [explicit CMU](same-fonts-final.jsonl)
and [new defaults](defaults-final.jsonl). Earlier development samples are
retained separately. Do not mix their timings with this round.

## Equivalent families

The reference uses its CMU default. The candidate selects CMU explicitly.
Han uses Shanggu in both. The driver alternates by workload, with three
consecutive runs of each variant. First is empty project output, warm
is the median of two forced rebuilds. Wall, CPU, peak MiB and file sizes
are medians over all three. Aux excludes source, driver logs and PDF.
Peak sums simultaneous process-tree working sets sampled every 50 ms.
Shared pages may be counted twice, short processes or peaks missed.
System caches and host activity were not controlled. No simultaneous local
document or release builds. The extra stock Han run overlapped a font
staging check. Startup probes ran between Latin and Han. Absolute costs
vary considerably between batches. See [protocol](audit.md).

| Input | First s | Warm s | Wall s | Change | CPU s | Peak MiB | Change | Aux files | Aux bytes | PDF bytes | Pages | Paths |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| latin | 20.32 → 30.91 | 8.90 → 18.04 | 9.14 → 18.17 | +98.9% | 8.69 → 16.98 | 281.13 → 248.75 | -11.5% | 6 → 5 | 93994 → 51581 | 4915 → 5471 | 2 → 2 | 0 → 0 |
| han | 20.12 → 41.64 | 12.46 → 19.42 | 13.28 → 21.66 | +63.1% | 11.69 → 19.17 | 285.77 → 298.34 | +4.4% | 6 → 5 | 321323 → 104168 | 11651 → 77330 | 7 → 7 | 0 → 0 |
| mixed | 18.80 → 18.74 | 10.50 → 18.37 | 10.62 → 18.48 | +73.9% | 10.05 → 17.23 | 285.33 → 259.59 | -9.0% | 6 → 5 | 100452 → 66567 | 10856 → 21664 | 1 → 1 | 0 → 0 |
| local | 19.06 → 19.25 | 11.36 → 18.82 | 11.49 → 19.25 | +67.5% | 10.34 → 17.67 | 283.54 → 229.25 | -19.1% | 6 → 5 | 101961 → 58965 | 8033 → 11144 | 1 → 1 | 0 → 0 |
| egypt | 32.81 → 17.06 | 25.42 → 18.56 | 26.78 → 18.09 | -32.5% | 24.05 → 17.12 | 285.46 → 250.53 | -12.2% | 8 → 5 | 242663 → 53321 | 11270 → 12797 | 1 → 1 | 0 → 0 |
| khitan | 40.75 → 17.93 | 28.49 → 18.46 | 29.46 → 18.02 | -38.8% | 25.91 → 17.27 | 284.99 → 245.29 | -13.9% | 8 → 5 | 278984 → 54035 | 10412 → 13218 | 1 → 1 | 0 → 0 |
| repeat | 24.89 → 36.23 | 11.10 → 18.47 | 11.21 → 22.47 | +100.5% | 10.66 → 20.25 | 284.04 → 242.41 | -14.7% | 8 → 5 | 257615 → 53073 | 3221 → 3655 | 1 → 1 | 200 → 200 |
| distinct | 30.75 → 35.78 | 20.94 → 18.71 | 21.39 → 18.81 | -12.1% | 19.30 → 17.16 | 284.11 → 242.79 | -14.5% | 8 → 5 | 215135 → 61936 | 3203 → 2918 | 1 → 1 | 100 → 100 |
| combined | 85.50 → 39.35 | 56.54 → 21.10 | 56.68 → 21.57 | -61.9% | 53.53 → 20.58 | 288.86 → 265.45 | -8.1% | 8 → 5 | 867333 → 94286 | 33637 → 39867 | 5 → 5 | 180 → 180 |

## Actual defaults

These samples omit the explicit CMU override. The same Han fixture retains
its Shanggu declaration. First-page Latin extraction had 72 lines with
CMU on both engines and 44 with Libertinus, including the folio. All three
Latin PDFs contain 3,602 non-whitespace characters. All three Han PDFs
contain 12,007, including 800 occurrences of U+884C. The Han footers change
from CMU to Libertinus. Equal page counts alone do not prove identical
line breaking or geometry.

| Input | First s | Warm s | Wall s | Change | CPU s | Peak MiB | Change | Aux files | Aux bytes | PDF bytes | Pages | Paths |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| latin | 20.32 → 35.21 | 8.90 → 17.81 | 9.14 → 18.22 | +99.4% | 8.69 → 17.22 | 281.13 → 229.98 | -18.2% | 6 → 5 | 93994 → 55118 | 4915 → 5746 | 2 → 2 | 0 → 0 |
| han | 20.12 → 34.05 | 12.46 → 18.04 | 13.28 → 18.57 | +39.8% | 11.69 → 17.50 | 285.77 → 321.98 | +12.7% | 6 → 5 | 321323 → 106682 | 11651 → 77267 | 7 → 7 | 0 → 0 |

## Single-process startup

Run python tests/startup.py from a clean source snapshot. One invocation
per case, same short paragraph, no latexmk. The fontspec probe uses only a
regular face. IMPE sets three families with styles and initializes the layout.
The observed difference includes the class, packages and font configuration.
It cannot all be attributed to Lua callbacks.

| Case | Wall s | Sampled CPU s | Peak MiB | Loaded fonts |
|---|---:|---:|---:|---:|
| article | 8.61 | 7.91 | 149.04 | 15 |
| fontspec | 10.04 | 9.38 | 159.93 | 20 |
| impe | 16.17 | 14.80 | 189.57 | 34 |
| override | 16.78 | 15.36 | 187.30 | 34 |

## What changed

* LuaHBTeX startup, luaotfload initialization and the class feature set are
  paid on each process. Native text has no external rendering process to
  eliminate in the reference. The plain Latin case loads neither the stack
  renderer nor outlines. Its CPU regression cannot be explained by stack
  composition. Startup probes above isolate a lower bound for engine costs.
  The routing fast path caches the last face per binding and indexes ranges
  by interval. It does not retain one entry per successive input character.
* Han uses the same ShangguSerif-Regular, 10.959 bp, 43 lines on the first
  page and identical glyph outline table size (4,112 bytes). Both hmtx and
  loca are 91,272 bytes each in both subsets. Lua includes a 97,788-byte
  cmap absent from the reference subset. The embedded streams expand to
  286,232 and 188,428 bytes respectively. Removing font tables, substituting
  smaller fonts or rasterizing would change the deliverable. The larger
  live HarfBuzz character tables remain a memory cost. Adjacent closing and
  opening punctuation shares blank space. Page geometry, font scale and
  paragraph leading were retained. Exact line boundaries can still differ.
* Single-use validated SVG paths up to 8192 bytes draw inline with clipping.
  The second occurrence promotes a path to a shared PDF form. The 100-asset
  case has zero forms and the 200-use case has one. The earlier 32,019-byte
  development PDF spent most of its space on separate forms. Stacks avoid
  Python launch, request files and repeated external layout passes. Their
  PDF size includes marked content and actual glyph placement.
* Equal page counts are a useful check, not proof of identical results.

* The candidate was faster in four workloads. Ordinary Latin and repeated
  SVGs were approximately twice as slow. The repeated drawing saves PDF
  objects but also pays setup, validation and clip/placement costs. Its
  warm median (18.47 s) is close to the ordinary CMU case (18.04 s).
  This does not isolate a per-drawing cost. The single-use graphic case
  kept all 100 paths. MuPDF counted 100 EHFC controls and 100 Khitan
  fillers in their respective workloads on both versions.
* Eight of nine matched workloads reduced sampled working set. Chinese
  increased by 4.4% with matching faces and by 12.7% with default Latin
  text. The 2.0 router remembers the current CJK font and resolves TeX
  faces without asking fontspec to instantiate every face for existence
  checks. The Latin recorder shows only the router among the IMPE Lua
  modules. The override fixture records no Libertinus cache or font input.
  The 1.1.5 build also has different launcher and auxiliary-file costs.
  These differences and the small sample size limit extrapolation.

## Reproduce the comparisons

Use fresh source directories for 70b156f and the candidate. Copy the
candidate tests/benchmark.py, tests/startup.py and tests/fixtures into
each. Set the same absolute catalog font root through impe.local.tex.
Run python tests/startup.py on the candidate. For each of latin, han,
mixed, local, egypt, khitan, repeat, distinct and combined, replace CASE
below and run the first command on the reference, the second on the
candidate. The third is only for latin and han. The output parent may
exist but each individual case directory must be new.

```powershell
python tests/benchmark.py tmp/measured --baseline --only CASE
python tests/benchmark.py tmp/measured --cmu --only CASE
python tests/benchmark.py tmp/stock --only CASE
```

The Han test starts from impeart and explicitly enables Shanggu on both
versions. This isolates text defaults from language-specific layout changes.
The search environment still had the existing user TEXMF tree during the
measurements. The project and font settings came from the selected snapshot.

## Distribution footprint

Windows, logical bytes summed over files in separate fresh TEXMF roots.
External system fonts, user caches and the TeX distribution are excluded.

| Candidate | ZIP bytes | Installed bytes | Font binaries |
|---|---:|---:|---:|
| Core | 116,713 | 436,199 | 0 |
| Full | 219,638,070 | 389,987,780 | 389,443,424 |

The local 1.1.5 tree occupied 557,564,353 bytes, including 499,536,695
under assets. It had a different font inventory. Excluding assets gives
58,027,658 bytes versus 436,199 in Core. Adding the same 387,306,583
bytes of shared font data to each non-asset tree gives 445,334,241 and
387,849,412 bytes respectively (using Core for the new tree). This is
a normalized estimate, excluding new Full notices and extra fonts.
No matching 1.1.5 ZIP was measured.

## 2026-12-16 supplement • Chinese emphasis

The 60 builds above retain the previous defaults and package inventory.
The following microbenchmark compares 20872e9 to de6ca48, same Windows
machine, TeX Live 2025, isolated TEXMFHOME and catalog root. Compile
tests/chinese-routing-speed.tex with each source snapshot. It routes a
fresh copy of 10,000 synthetic glyph nodes, discards the first call for
each style and measures five calls with Lua os.clock. The median measures
routing CPU only, excluding shaping, line breaking, PDF and startup.

| Style | 20872e9 ms | de6ca48 ms |
|---|---|---|
| Upright | 33, 33, 34, 47, 36 (34) | 32, 38, 63, 41, 44 (41) |
| Italic | 36, 35, 31, 33, 34 (34) | 70, 74, 75, 78, 63 (74) |

Upright skips the coverage scan. An all-italic list now costs about
40 ms more per 10,000 characters in this sample, roughly double the old
routing time. One scan is shared by the affected scopes in each list.
These short samples vary with host activity and cannot predict whole
document time. The ordinary document regressions and higher Chinese
memory use above remain open. The new Full package includes five extra
faces and must be measured separately from the table above.

After the font revision Core measures 118,329 ZIP bytes and 441,235
installed bytes. Full measures 269,998,881 ZIP bytes and 476,963,471
installed bytes in a fresh tree with 144 approved faces.
