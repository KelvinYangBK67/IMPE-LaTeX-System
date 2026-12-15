# Windows measurements, 15 December 2026

Windows, TeX Live 2025, archived 70b156f and the Lua runtime at d6f8e58,
immediately before the CJK ToUnicode slot repair. See [protocol](audit.md).
Use [1.1.5](baseline-windows.jsonl) and [2.0](candidate-windows.jsonl)
for all 54 exit codes, wall seconds, sampled CPU seconds, peak process-tree
working sets and byte counts. Both trees used the same fonts and relative
output paths. Each input ran three times. First means empty document output,
not a system cache flush. Warm is the median of two forced rebuilds. All
other timing and size columns use the median of all three runs. Pages and
visible paths are from the third PDF. No concurrent release or full suite
during the candidate. A short overlap with local tests affected the initial
reference Latin run. Host load, thermal state and engine caches were
uncontrolled. CPU and elapsed times changed substantially within each batch.
These are observed costs on this host, not universal ratios.

| Input | First s | Warm s | Wall s | Change | CPU s | Peak MiB | Change | Aux files | Aux bytes | PDF bytes | Pages | Paths |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| latin | 21.00 → 37.45 | 9.95 → 19.52 | 9.96 → 19.80 | +98.8% | 9.23 → 17.86 | 281.19 → 247.96 | -11.8% | 6 → 5 | 93994 → 53139 | 4915 → 5470 | 2 → 2 | 0 → 0 |
| han | 18.02 → 33.44 | 5.54 → 8.82 | 5.83 → 9.49 | +63.0% | 5.55 → 8.97 | 285.77 → 342.54 | +19.9% | 6 → 5 | 321323 → 105726 | 11653 → 77330 | 7 → 7 | 0 → 0 |
| mixed | 9.16 → 8.00 | 4.91 → 7.97 | 4.96 → 8.00 | +61.2% | 4.78 → 7.53 | 285.26 → 269.90 | -5.4% | 6 → 5 | 100453 → 68119 | 10856 → 21662 | 1 → 1 | 0 → 0 |
| local | 8.76 → 9.19 | 5.06 → 8.90 | 5.09 → 9.08 | +78.1% | 4.89 → 8.80 | 283.41 → 253.31 | -10.6% | 6 → 5 | 101962 → 60525 | 8034 → 11144 | 1 → 1 | 0 → 0 |
| egypt | 26.75 → 8.16 | 11.66 → 8.05 | 12.27 → 8.16 | -33.5% | 11.34 → 7.89 | 285.29 → 246.12 | -13.7% | 8 → 5 | 242663 → 54878 | 11271 → 12797 | 1 → 1 | 0 → 0 |
| khitan | 21.14 → 7.99 | 11.80 → 7.31 | 12.09 → 7.50 | -38.0% | 11.36 → 7.27 | 285.00 → 266.89 | -6.4% | 8 → 5 | 278983 → 55592 | 10413 → 13216 | 1 → 1 | 0 → 0 |
| repeat | 13.69 → 14.68 | 9.81 → 9.02 | 9.97 → 10.38 | +4.1% | 9.59 → 9.97 | 283.84 → 244.64 | -13.8% | 8 → 5 | 257616 → 54630 | 3220 → 3655 | 1 → 1 | 200 → 200 |
| distinct | 14.48 → 15.06 | 9.40 → 7.39 | 9.69 → 7.48 | -22.8% | 9.30 → 7.27 | 283.79 → 249.81 | -12.0% | 8 → 5 | 215135 → 63493 | 3202 → 2918 | 1 → 1 | 100 → 100 |
| combined | 37.94 → 16.93 | 25.14 → 8.52 | 25.55 → 8.79 | -65.6% | 24.89 → 8.59 | 289.59 → 289.85 | +0.1% | 8 → 5 | 867333 → 95837 | 33636 → 39875 | 5 → 5 | 180 → 180 |

## What changed

* LuaHBTeX startup, luaotfload initialization and the class feature set are
  paid on each process. Native text has no external rendering process to
  eliminate in the reference. The plain Latin case loads neither the stack
  renderer nor outlines. Its CPU regression cannot be explained by stack
  composition. We have no isolated estimate of startup versus TeX macro time.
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
  The Han run initially extracted U+FA08 for U+884C. The mapping fix is
  verified separately against the identical source. Do not mix the later
  correctness build into the isolated timing series. Repeated graphics and
  ordinary text regressions, plus Han memory, remain open.

## Installation measurements

Logical file sizes on Windows, excluding TeX Live, OS fonts and the user's documents. The local 1.1.5 tree included scripts/impe/xsr-venv and the builder. The candidate had no Python environment. Both 2.0 packages were installed from the first successful staged release into separate empty TEXMF roots. The reference column normalizes the existing 1.1.5 installation to the same asset set. A fresh 1.1.5 Core archive was unavailable.

| Installed bytes | 1.1.5 normalized | 2.0 development | Change |
|---|---:|---:|---:|
| Core | 58,027,658 | 418,358 | −99.3% |
| Full | 445,334,241 | 387,725,144 | −12.9% |

The entire 1.1.5 installation occupied 557,564,353 bytes, including 499,536,695 asset bytes. Subtract that directory for the Core estimate. For Full, add the 387,306,583 bytes of approved assets found in both trees at matching paths and sizes. The two candidate installations include different generated local font settings. ZIP sizes in the first successful build were 108,874 and 217,999,779 bytes. The local dist directory held older 1.1.0 ZIPs, unsuitable for comparison. These numbers represent snapshots and exclude later fixes.
