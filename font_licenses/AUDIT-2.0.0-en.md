# Full font audit • 2.0.0

[繁體中文](AUDIT-2.0.0.md)

The 131 binaries in the [prior audit](AUDIT-1.1.0.md) match the exact
paths and SHA-256 records in [the notices](FONT-NOTICES.md). Fourteen of the 17
previously excluded binaries remain outside the manifest. The eight new
Libertinus files were read from TeX Live 2025. All eight carry the same
copyright and OFL 1.1 notice in OpenType name IDs 0, 13 and 14 (notice 62).
The original five files include four [Shanggu](https://github.com/GuiWonder/Shanggu)
faces and a separate ZhuqueFangsong-Regular.ttf, copyright 2023 JadeFoci.
Its metadata also declares OFL 1.1. The source of
[Libertinus](https://github.com/alerque/libertinus) is independent.

Full therefore requires 144 exact files (134 OFL, eight unmodified Meltho,
one IPA and one MIT). Both the manifest and the notices are mandatory.
A change to any binary requires renewed review. Neither SIM nor Fandol
is distributed. Core contains no font binaries. This audit checks artifact
identity and recorded licensing, not independent proof of authorship.

## Final Chinese defaults

The [v1.530 release](https://github.com/lxgw/LxgwWenkaiTC/releases/tag/v1.530)
Regular and Medium TTF digests match the release API. Zhuque remains for
explicit writing overrides. The [v2.010 TTF archive](https://github.com/takushun-wu/WenJinMincho/releases/tag/v2.010)
has SHA-256 23d9a874bd7740eff67da7eee1412c7cb0ed5ddbcc2f65eef0bb0f3c55b07833.
All three extracted planes matched the local files byte for byte. This resolves
the three WenJin exclusions from the previous audit. See notices 63 and 64.
Ship unmodified binaries with the complete tagged upstream licenses, including
the component credits and reserved names. Do not sell the fonts on their own.
