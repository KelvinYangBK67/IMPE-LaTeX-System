# Extending IMPE

[繁體中文](EXTENDING-zh.md)

Extend fonts, layouts and features through the catalog and namespaced modules.
Use `core/` for mechanisms shared across multiple families or scripts.

## Adding an Ordinary Font Family

Add a `\FontRegisterFamily{...}` entry to
`catalog/impe-fonts-catalog.tex`. Define an `id`, `defaultmode`, and the needed
`local` and/or `global` metadata. Reuse existing fields such as `script`,
`language`, `features`, `unicodeblocks`, `inlinebehavior`, and `layout`. Font files
under the optional local library are addressed through `\CatalogFontRoot`.

Store face names, roots and style metadata during registration. Check that
an unused preset leaves the font count unchanged. Exercise first selection,
a style switch and repeated use, then check strict and soft diagnostics with
a missing file. See `tests/lazy-fonts.tex` and `tests/check_installed_flow.py`.

When a face serves several scripts, register the font resource separately
from its Unicode Writing Profile. Use `\UseWriting`, `\DeclareWriting`,
`\Font` and `\Writing` to check bindings. Existing `\UseFont` presets and
family shortcuts retain their behavior. The implementation lives in
`core/fonts/impe-fonts-usewriting.tex` and its style/fallback modules.
See [Writing API](USEWRITING-1.0.5.md).

## Adding Script-Specific Behavior

First use catalog metadata and the range declarations in
`catalog/fonts/impe-font-range-profiles.tex`. Add a namespaced
`modules/fonts/impe-font-<name>.tex` module through `specialmodule` for
behavior requiring a dedicated builder or command. Keep generic routing rules
in the core routing layer.

## Adding a Layout

Implement reusable internal components in
`modules/layout/impe-layout-components.tex`, then register the public preset
with `\LayoutPresetRegister{...}` in `catalog/impe-layouts-catalog.tex`.
Specify its `targets` and the applicable `page`, `text`, `head`, `book`, or
`slides` components. Document the public id in both layout references and test
it with each declared class target.

## Adding a Feature

Place the implementation in a namespaced
`modules/features/impe-feature-<id>.tex` file and map the public id with
`\FeatureCatalogEntry{id}{file}` in `catalog/impe-features-catalog.tex`.
Aliases may map to the same module when they are intentional public names.
Document the interface in both feature references and test loading through
`\UseFeature` or `\UseFeatures`.

## When a Core Change Is Appropriate

Change `core/` for reusable mechanisms shared across families or scripts.
Express values of `script`, `language`, `features`, `unicodeblocks`,
`inlinebehavior`/layout metadata, and `specialmodule` through the catalog or a
specialized module. Add focused regression coverage for new generic mechanisms.

## Tests and Documentation

An extension should include a minimal regression when its behavior needs
long-term protection, matching English and Traditional Chinese reference
updates, and any required manual or showcase change. Use public fixtures for
portable regression checks and the [approved font inventory](RELEASE.md)
for release verification.
