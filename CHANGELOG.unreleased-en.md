# Changes after the 2.0.0 candidate

The [English](CHANGELOG.md) and [Traditional Chinese](CHANGELOG-zh.md)
changelogs cover the 2.0.0 candidate. Record subsequent changes here.
The release date awaits maintainer confirmation.

- Preserve native Beamer theorems and explicit theorem opt-outs with math (#72).
- Add `\UseSubtitleStyle`, report covers and bilingual report starters.
- Scope failed font requests to the registry revision and improve fallback diagnostics.
- Breaking API change for 2.0.0. Replace `\UseFonts`, `\UseFeatures` and
  `\UseLayouts` with `\UseFont`, `\UseFeature` and `\UseLayout`. Each accepts
  one ID or a comma-separated list in input order.
- Replace `\UseLocalFont` and `\UseLocalFonts` with `\UseFont{ids}[local]`.
  Replace `\UseGlobalFont`, `\UseGlobalFonts`, `\UseMainFont`, `\UseMainFonts`
  and the removed `globalfonts` and `mainfonts` keys with a separate
  `\UseFont{ids}[global]`. Only `layout`, `fonts` and `features` remain in
  `\UseTemplateSet`. The `fonts` key uses each preset's automatic mode.
- Replace `\UseNextSystem{...}` with `\UseTemplateSet{...}`. The feature IDs
  `bib` and `header` have been removed. Use `citations` and `headers` in
  `\UseFeature` or the `features` list.
