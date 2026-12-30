# Changes after the 2.0.0 candidate

[繁體中文](CHANGELOG.unreleased.md)

The [English](CHANGELOG-en.md) and [Traditional Chinese](CHANGELOG.md)
changelogs cover the 2.0.0 candidate. Record subsequent changes here.
The release date awaits maintainer confirmation.

- Fixed the isolated form of the Manchu genitive suffix (U+180E followed by U+1873) in older fonts with a verified final form. Horizontal and vertical text share the check and preserve native suffix forms.
- In horizontal text, activated Mongolian, Mongolian Baiti, Manchu and Old Uyghur presets now embed Unicode words vertically by default. Manchu and Baiti now bind the shared Mongolian range. Existing binding precedence is unchanged. Plain local shortcuts remain horizontal and the `v` forms remain vertical.
- Horizontal Tangut and Nüshu text can wrap between characters. Khitan Small Script can stretch and wrap between complete blocks. All three follow Han spacing and punctuation rules. Tangut font coverage now includes the Components Supplement and iteration mark.
- Load `hyph-sa.pat.txt` on demand for Sanskrit Devanagari bindings. Long words and compounds can wrap without a printed hyphen. Hindi and Latin transliteration keep their existing line breaks. If the patterns are missing, the log recommends installing `hyphen-sanskrit` once per run.
- Determine text direction independently in ordinary `l`, `c` and `r` table cells. Final periods and exclamation marks now appear on the left of right-to-left sentences, including Arabic and Hebrew. Column alignment and order are unchanged.
- Keep Tibetan marks U+0F0D through U+0F11 and U+0F14 with the preceding syllable, even across a word space. Preserve the width, stretch and shrink of the space between two shads.
- Keep danda (।, U+0964) and double danda (॥, U+0965) with the preceding word at line breaks. Preserve the width, stretch and shrink of an intervening word space and leave unspaced text unspaced.
- Chinese book and article contents now reserve the widest number at each level plus 0.8 em. Unnumbered entries start at the number column. Starred headings no longer add entries automatically. Removed `\NoTocNext` and `\NextNoTocNext`. Use `\addcontentsline` for explicit entries.
- Use Latin Modern Mono for English and Chinese in all three classes. Keep Libertinus Serif, Libertinus Sans and the existing math settings. Preserve native `\setmonofont` overrides when activating a Latin preset later.
- Leave short command names free until activation. Enable the corresponding presets with `\UseFont` or the `fonts` key of `\UseTemplateSet` before using `\SA`, `\HI` or `\MOv`. Local `\Font` and `\Writing` calls still work independently and do not register shortcuts.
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
