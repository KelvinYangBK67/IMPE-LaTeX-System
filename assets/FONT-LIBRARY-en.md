# Font-library assets

[繁體中文](FONT-LIBRARY.md)

The Git repository tracks source files; local font binaries live under `assets/fonts/`.

`assets/fonts/` is the expected local font-library location used by
`scripts/build_release.ps1` when it constructs the full distribution. Public
full packages include only exact font paths listed in
`font_licenses/approved-public-fonts.txt` after redistribution review.
Unlisted fonts are excluded from the public archive, regardless of the local
library contents. The local library remains unchanged.

The Core distribution contains the runtime and documentation. Fontspec resolves installed fonts directly; users
may also provide a local library through `impe.local.tex` or
`\SetCatalogFontRoot{...}`.

Keep local font binaries in `assets/fonts/` and consult `font_licenses/` and
`docs/FONTS-en.md` for licensing and sourcing notes.
