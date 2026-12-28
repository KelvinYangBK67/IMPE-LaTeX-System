# Changes after the 2.0.0 candidate

[繁體中文](CHANGELOG.unreleased.md)

The [English](CHANGELOG-en.md) and [Traditional Chinese](CHANGELOG.md)
changelogs cover the 2.0.0 candidate. Record subsequent changes here.
The release date awaits maintainer confirmation.

- Chinese book and article contents now reserve the widest number at each level plus 0.8 em. Unnumbered entries start at the number column. Starred headings no longer add entries automatically. Removed `\NoTocNext` and `\NextNoTocNext`. Use `\addcontentsline` for explicit entries.
- Preserve native Beamer theorems and explicit theorem opt-outs with math (#72).
- Add `\UseSubtitleStyle`, report covers and bilingual report starters.
- Scope failed font requests to the registry revision and improve fallback diagnostics.
- Breaking API change for 2.0.0. Replace `\UseFonts`, `\UseFeatures` and
  `\UseLayouts` with `\UseFont`, `\UseFeature` and `\UseLayout`. Each accepts
  one ID or a comma-separated list in input order.
- Use `\Font` or `\Writing` for local text and `\UseFont` for global presets. Template keys are layout, fonts and features.
- Resolve overlapping ranges in explicit declaration order. Allow breaks between adjacent images by default. Traditional Chinese is the source language.
- Replace `\UseNextSystem{...}` with `\UseTemplateSet{...}`. The feature IDs
  `bib` and `header` have been removed. Use `citations` and `headers` in
  `\UseFeature` or the `features` list.
