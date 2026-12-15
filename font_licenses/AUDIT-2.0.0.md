# Full font audit • 2.0.0

The 131 binaries in the [prior audit](AUDIT-1.1.0.md) match the exact
paths and SHA-256 records in [the notices](FONT-NOTICES.md). The 17
previously excluded binaries remain outside the manifest. The eight new
Libertinus files were read from TeX Live 2025. All eight carry the same
copyright and OFL 1.1 notice in OpenType name IDs 0, 13 and 14 (notice 62).
The five Shanggu preset files include four [Shanggu](https://github.com/GuiWonder/Shanggu)
faces and a separate ZhuqueFangsong-Regular.ttf, copyright 2023 JadeFoci.
Its metadata also declares OFL 1.1. The source of
[Libertinus](https://github.com/alerque/libertinus) is independent.

Full therefore requires 139 exact files (129 OFL, eight unmodified Meltho,
one IPA and one MIT). Both the manifest and the notices are mandatory.
A change to any binary requires renewed review. Neither SIM nor Fandol
is distributed. Core contains no font binaries. This audit checks artifact
identity and recorded licensing, not independent proof of authorship.
