# Windows measurements

See [protocol and environment](audit.md). Each pair gives 1.1.5 → development snapshot (b58e869 with in-progress font and asset edits, before final bidi changes). All 54 commands returned zero. These timings include competing builds. The first run starts with an empty project output directory, without resetting system caches. Warm wall is the median of two forced rebuilds. Remaining metrics are medians across all three runs. Sizes are bytes. PDF page and path counts refer to the final run. Different output and page counts preclude an equivalent-work speedup claim.

| Input | First s | Warm s | Wall s | Change | CPU s | Peak MiB | Aux files | Aux bytes | PDF bytes | Pages | Paths |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| latin | 14.80 → 36.66 | 13.00 → 18.85 | 13.88 → 19.59 | +41.1% | 11.05 → 17.67 | 281.11 → 259.71 | 6 → 5 | 94093 → 52541 | 4914 → 5470 | 2 → 2 | 0 → 0 |
| han | 25.58 → 35.89 | 13.92 → 17.65 | 14.05 → 17.90 | +27.4% | 12.94 → 16.48 | 285.77 → 332.31 | 6 → 5 | 321723 → 110431 | 11648 → 79027 | 7 → 8 | 0 → 0 |
| mixed | 25.10 → 18.77 | 14.41 → 16.98 | 14.52 → 17.17 | +18.3% | 13.27 → 16.09 | 285.39 → 272.22 | 6 → 5 | 102201 → 68605 | 10852 → 21662 | 1 → 1 | 0 → 0 |
| local | 24.94 → 21.41 | 14.27 → 13.78 | 14.48 → 14.52 | +0.3% | 13.41 → 12.72 | 283.69 → 251.24 | 6 → 5 | 102879 → 60566 | 8032 → 11144 | 1 → 1 | 0 → 0 |
| egypt | 48.00 → 9.27 | 36.20 → 17.28 | 36.88 → 14.90 | -59.6% | 33.30 → 14.41 | 284.79 → 243.28 | 8 → 5 | 246202 → 54694 | 11267 → 12903 | 1 → 1 | 0 → 0 |
| khitan | 55.75 → 20.07 | 36.28 → 12.78 | 36.62 → 15.51 | -57.6% | 34.19 → 14.09 | 284.98 → 267.50 | 8 → 5 | 282531 → 55395 | 10415 → 13341 | 1 → 1 | 0 → 0 |
| repeat | 39.83 → 49.25 | 25.67 → 16.93 | 27.40 → 16.95 | -38.1% | 25.52 → 16.14 | 283.78 → 244.46 | 8 → 5 | 257679 → 54043 | 3218 → 3546 | 1 → 1 | 200 → 200 |
| distinct | 16.64 → 34.33 | 18.43 → 21.69 | 16.64 → 33.19 | +99.4% | 15.25 → 31.33 | 284.42 → 269.61 | 8 → 5 | 214611 → 62976 | 3201 → 32019 | 1 → 1 | 100 → 100 |
| combined | 102.89 → 34.86 | 37.35 → 19.82 | 42.95 → 20.18 | -53.0% | 41.17 → 19.06 | 288.92 → 289.25 | 8 → 5 | 879982 → 96685 | 33636 → 40001 | 5 → 5 | 180 → 180 |

## Installation measurements

Logical file sizes on Windows, excluding TeX Live, OS fonts and the user's documents. The local 1.1.5 tree included scripts/impe/xsr-venv and the builder. The candidate had no Python environment. Both 2.0 packages were installed from the first successful staged release into separate empty TEXMF roots. The reference column normalizes the existing 1.1.5 installation to the same asset set. A fresh 1.1.5 Core archive was unavailable.

| Installed bytes | 1.1.5 normalized | 2.0 development | Change |
|---|---:|---:|---:|
| Core | 58,027,658 | 418,358 | −99.3% |
| Full | 445,334,241 | 387,725,144 | −12.9% |

The entire 1.1.5 installation occupied 557,564,353 bytes, including 499,536,695 asset bytes. Subtract that directory for the Core estimate. For Full, add the 387,306,583 bytes of approved assets found in both trees at matching paths and sizes. The two candidate installations include different generated local font settings. ZIP sizes in the first successful build were 108,874 and 217,999,779 bytes. The local dist directory held older 1.1.0 ZIPs, unsuitable for comparison. These numbers represent snapshots and exclude later fixes.

For follow-up, isolate the machine, pin the same files and engine versions, and alternate the reference and candidate runs. Check pagination and outlines before drawing conclusions. Investigate larger Han font subsets, per-asset PDF forms and startup cost. A shared path emitted 200 visible drawings in the repeated case. Both distinct cases had 100 drawn paths. Drawing counts alone do not prove equal outlines.
