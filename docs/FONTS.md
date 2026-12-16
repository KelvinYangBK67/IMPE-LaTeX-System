# Fonts

[繁體中文](FONTS-zh.md)

The four classes use Libertinus for Latin text. Chinese mode adds Shanggu
with LXGW WenKai TC emphasis and WenJin fallback. Math settings are unchanged. Put `\UseFont{cmu}[global]`
before other global choices to restore 1.1.5 Latin text. Full bundles the
defaults. For Core install TeX Live libertinus-fonts and, for Chinese,
put Shanggu and [WenKai TC Regular and Medium](https://github.com/lxgw/LxgwWenkaiTC/releases/tag/v1.530)
in shanggu/ and [WenJin Mincho TTF P0/P2/P3](https://github.com/takushun-wu/WenJinMincho/releases/tag/v2.010)
in wenjin/ under the font root. Missing Han characters are reported after
Shanggu and WenJin. A gap in Kai coverage switches the Chinese italic span
to 95% upright, preserving Shanggu bold. Alternatively select
another Chinese family. Use LuaLaTeX or latexmk -lualatex in the editor.

[ADR 001](migration/ADR-001-default-fonts.md)

## When fonts load

`\DeclareWriting` stores a configuration. A shared preamble can activate
`\UseFonts{egyptian,khitan_small}` without loading either font for a Latin
chapter. On a matching character the router resolves the file and reuses
instances by source, shaping request and size. Local commands build each
requested family on first selection. fontspec may inspect all shapes of that
family. Main Latin and math defaults can require earlier setup.

A missing explicit `file=` or `font=` resource or a required stack font
raises an error when needed. Ordinary families with `fallbackmode=soft`
warn and use a substitute. When the file exists but lacks a character,
the CJK coverage policy below applies.

## Writing Profiles and Font Resources

The recommended simple interface is still \UseFont{preset} (including all
historical IDs). The advanced interface separates a **Unicode Writing Profile**
(script-specific routing and renderer behavior) from a **font resource/pack**
(the actual typefaces and available faces). A font-pack override does not
change the Writing Profile. The release provides 69 curated profiles,
85 resource aliases, and all 59 original preset IDs.

```tex
\UseWriting{[shanggu]chinese}
\DeclareWriting{han-note}{[shanggu,stylemap=full,italic=zhuque]chinese}
\begin{document}
\Font{han-note}{漢字}
\Writing{[tiro]devanagari}{संस्कृतम्}
\end{document}
```

\UseWriting{[pack,options]profile} activates a global writing/font binding;
\DeclareWriting{name}{config} only saves the configuration. \Font{name}[overrides]{text}
and \Writing{config}{text} force one local font/renderer throughout the supplied
text and need no earlier \UseWriting or \UseFont call.
Use \UseFont{preset}[local|global] to retain the existing preset loading model.
The existing shorthand commands (\SA, \JP, \MOv, etc.) remain supported.

**Only CJK** participates in automatic glyph-miss fallback. The IMPE backend
checks a missing character in explicitly available faces according to the
Serif/Sans × Regular/Bold × Upright/Italic (2×2×2) Style Matrix. It first
tries the active font resource's ranked faces, then registered fonts with the
same Writing Profile. Chinese, Japanese and Korean remain separate. A face that exists but
does not contain the character does not block further fallback. Registration
during the document updates the chain; candidate-font cache changes do not
silently retain an old selection. Non-CJK automatic missing-glyph fallback
is deliberately out of scope. For overlapping ranges, the first explicit choice wins within its priority tier.

For syntax, complete option and alias lists, and caveats, see
[Writing and font selection](USEWRITING-1.0.5.md).

## Structure

```text
core/fonts/      stable framework logic
catalog/impe-fonts-catalog.tex
modules/fonts/   special font-support modules
assets/fonts/    separately managed local font library
```

The public subsystem entry is:

```text
core/fonts/impe-fonts-system.tex
```

## Responsibilities

### `core/fonts/`

This layer owns the stable mechanics:

- defaults
- style fallback resolution
- writing model
- script / behavior handling
- declaration interface
- family registry behavior

Current core files:

- `impe-fonts-system.tex`
  Public entry for the font subsystem. It loads the defaults layer, the family registry, and `catalog/impe-fonts-catalog.tex`.
- `impe-fonts-defaults.tex`
  Loads the internal font layers and defines the default values for scope, script class, fallback mode, writing model, behavior, and backend.
- `impe-fonts-style.tex`
  Resolves style fallback chains such as `bold`, `italic`, `bolditalic`, `sans*`, and `mono*`.
- `impe-fonts-writing.tex`
  Defines and validates the writing model fields: inline axis, inline direction, and block progression.
- `impe-fonts-script.tex`
  Applies the core defaults and validates internal routing state such as `scriptclass`, `preservespaces`, and backend choice.
- `impe-fonts-behavior.tex`
  Defines inline/block behavior routing, currently including normal, RTL, and
  Tibetan break behavior hooks.
- `impe-fonts-interface.tex`
  The main declaration engine. It parses registered family fields, resolves
  concrete font options, defines public commands, and owns the built-in
  `layout = vertical` route.
- `impe-fonts-registry.tex`
  Stores low-level declaration entries before they are turned into usable local/global families.
- `impe-fonts-registry-modes.tex`
  Tracks family loading mode (`local` / `global`) and performs on-demand family activation.
- `impe-fonts-helpers.tex`
  Small shared helper primitives used by the font framework.

### `catalog/impe-fonts-catalog.tex`

This is the centralized registration file.

It declares:

- family ids
- command names
- font file paths
- script / language / feature metadata
- real local/global modes
- optional built-in layout routes and special module hooks

### `modules/fonts/`

This layer holds script-specific implementations that extend the stable generic core.

Current modules:

- `impe-font-pahlavi.tex`
  Pahlavi-specific shaping routing
- `impe-font-egyptian.tex`
  Egyptian Hieroglyphs font and automatic Unicode composition
- `impe-font-khitan_small.tex`
  Khitan Small Script native Lua stacking and explicit stack commands
- `impe-font-mlmodern.tex`
  NFSS/package integration for the `mlmodern` family

Notes:

- `layout = vertical` is now built into `core/fonts/impe-fonts-interface.tex`
- ordinary OpenType shaping is handled by normal registration fields: `script`, `language`, and `features`
- register new families with standard fontspec shaping in the catalog; reserve `modules/fonts/` for script-specific behavior

## Declaration Model

The font layer supports:

- global bindings
- local command families
- centralized family registration with `\FontRegisterFamily`

### Ordinary Local Family

This is the target format for normal user-added families. A normal local family
uses one directory under `assets/fonts/` and leaves future global
behavior:

```tex
\FontRegisterFamily{
  id = test,
  defaultmode = local,
  local = {
    command = TEST,
    name = test_local,
    path = \CatalogFontRoot/test/,
    regular = test_font.ttf,
    bold = test_font_bold.ttf,
    italic = test_font_italic.ttf,
    bolditalic = test_font_bolditalic.ttf,
    sans = test_sans.ttf,
    sansbold = test_sans_bold.ttf,
    sansitalic = test_sans_italic.ttf,
    sansbolditalic = test_sans_bolditalic.ttf,
    script = Devanagari,
    language = Sanskrit,
    features = { RawFeature = { script=deva } },
    fallbackmode = soft
  }
}
```

For a local command supply `command` and `regular`. An optional `name`
identifies the binding. Use `path` for a directory and `boldpath` or
`italicpath` for faces stored elsewhere. A local `\textsf` uses the
family's sans mapping. Supplying `mono` enables the local `\texttt`
mapping, with `monobold` for bold. Omitted coordinates follow the style matrix.

### Global families

A `global` block can supply a Latin or CJK primary or specify `unicodeblocks`
for selected ranges. Hindi, Sanskrit and Tibetan use ranges so other text
keeps its current face. Some local entries also expose global routing
through `rangeprofile`. A request for global mode needs a global declaration
or a usable range profile.

### CJK routing

`scriptclass=cjk` selects CJK handling. A regional Writing Profile determines
the fallback pool independently of the selected file. For a shared Han
code point, choose the intended form with `\JP{...}` or `\KR{...}` after
activating the preset. Use `\HN{...}` for Vietnamese Han-Nom.

### Direction and line breaking

The paragraph direction comes from TeX. Use the `RTL` environment for a
right-to-left paragraph and `\RL{...}` or `\LR{...}` for an explicit inline
direction. Alignment remains separate. The Lua router uses Unicode 18
direction classes to insert opposite-direction runs before shaping. The
implementation covers common mixed runs, with limits on isolates, neutrals
and arbitrary nested boxes. Check complex numbers and punctuation in context.

Thai uses TeX Live's `hyphen-thai` patterns. Tibetan text permits breaks
after U+0F0B before a Tibetan letter or sign. U+0F0C is the nonbreaking tsheg.

### Shaping, Layout, and Special Modules

`script`, `language`, and `features = { RawFeature = { script=... } }`
provide standard fontspec/OpenType shaping options.

`layout = vertical` selects the core built-in vertical layout route for existing
Mongolian, Manchu, and Old Uyghur-style entries. Its parameters are:

- `verticalstrategy`
- `verticalrotation`
- `verticalorigin`
- `verticaltopcorrection`

`specialmodule` is reserved for external or custom TeX support modules under
`modules/fonts/`, such as:

- `pahlavi`
- `khitan_small`
- custom module names created by local extensions

For backward compatibility, the core still treats old
`specialmodule = vertical` declarations as `layout = vertical` and emits a
deprecation warning. New catalog entries and generated entries use
`layout = vertical`.

## Registration Syntax

Font families are registered centrally in:

```text
catalog/impe-fonts-catalog.tex
```

The current model is based on `\FontRegisterFamily{...}` declarations.

An ordinary local entry looks like:

```tex
\FontRegisterFamily{
  id = hebrew,
  defaultmode = local,
  local = {
    command = HE,
    name = hebrew_local,
    path = \CatalogFontRoot/hebrew/,
    regular = NotoSerifHebrew-Regular.ttf,
    bold = NotoSerifHebrew-Bold.ttf,
    script = Hebrew
  }
}
```

In practice:

- `command` defines the local command name as a bare identifier
- `path` points to the font directory
- `regular` / `bold` / `italic` / `bolditalic` define concrete files
- `local = {...}` creates a local command family
- `global = {...}` binds a family into document-wide defaults
- `unicodeblocks = {...}` routes the specified Unicode blocks through LuaLaTeX
  transitions while retaining the existing main/sans/mono stack for other text
- `layout = vertical` selects the built-in vertical layout route
- `verticalstrategy` / `verticalrotation` / `verticalorigin` / `verticaltopcorrection` configure `layout = vertical`
- `specialmodule` selects an external/custom TeX module route
- standard OpenType shaping uses `script`, `language`, and `features`

### Routing precedence and scalability

Explicit local commands have final authority inside their brace scope. IMPE's
Unicode-range transitions pause there, so a command such as `\HI{...}`
keeps its local family over a global Devanagari owner. Leaving the command scope
restores automatic routing.

Lua compiles the active interval boundaries before shaping. The callback
uses the priority of the winning declaration. Local selections are recorded
as scoped node attributes.

## Minimal Examples

Automatic family-loading example:

```tex
\UseTemplateSet{
  fonts = {cmu,shanggu,hebrew,arabic}
}

\HE{שלום}
\AR{السلام}
```

Deliberate global override:

```tex
\UseFont{libertinus}[global]
```

This means:

- mode-free `fonts = {...}` follows each family's registered behavior
- `cmu` and `shanggu` apply their registered global behavior
- `hebrew` and `arabic` define their registered local commands
- an explicit `[global]` mode deliberately overrides that behavior

## Registered Families

The current catalog registers the following families. `fonts = {...}` follows
each family's registered automatic behavior; `globalfonts = {...}` is an
explicit request for global bindings; a family lacking a global definition
reports an error.

| Family id | Local command | Default mode | Global available | Notes |
|---|---|---|---|---|
| `cmu` | `-` | `global` | yes | CMU Latin family; global binding |
| `noto` | `NOT` | `local` | yes | Noto Latin family |
| `times` | `TIM` | `local` | yes | Windows Times/Arial/Consolas bundle |
| `gentium` | `GEN` | `local` | yes | Gentium Plus Latin family |
| `charis` | `CHA` | `local` | yes | Charis SIL Latin family |
| `libertinus` | `LIB` | `local` | yes | TeX Live Libertinus Serif/Sans/Mono family |
| `mlmodern` | `MLM` | `local` | no | MLModern legacy package route; math follows through the `math` feature |
| `anatolian` | `CA` | `local` | no | Carian |
| `coptic` | `CO` | `local` | no | Coptic |
| `bopomofo` | `ZY` | `local` | no | Bopomofo / Zhuyin |
| `cuneiform` | `CU` | `local` | no | Cuneiform |
| `glagolitic` | `GL` | `local` | no | Glagolitic |
| `italic` | `OI` | `local` | no | Old Italic |
| `hungarian` | `OH` | `local` | no | Old Hungarian |
| `runic` | `RU` | `local` | no | Runic |
| `armenian` | `HY` | `local` | no | Armenian |
| `hindi` | `HI` | `local` | yes | Hindi; global applies to Devanagari Unicode blocks with Hindi line-breaking behavior |
| `sanskrit` | `SA` | `local` | yes | Sanskrit; global applies only to Devanagari and Vedic Unicode blocks |
| `devanagari` | `DEV` | `local` | no | Devanagari generic family |
| `tamil` | `TA` | `local` | no | Tamil |
| `brahmi` | `BR` | `local` | no | Brahmi |
| `georgian` | `KA` | `local` | no | Georgian |
| `tibetan` | `TI` | `local` | yes | Tibetan; global applies only to the Tibetan Unicode block |
| `arabic` | `AR` | `local` | no | Arabic |
| `urdu` | `UR` | `local` | no | Urdu |
| `aramaic` | `IA` | `local` | no | Imperial Aramaic |
| `nabataean` | `NB` | `local` | no | Nabataean |
| `hebrew` | `HE` | `local` | no | Hebrew |
| `syriac` | `SY` | `local` | no | Syriac |
| `syriac_eastern` | `SYE` | `local` | no | Eastern Syriac |
| `kharosthi` | `KH` | `local` | no | Kharosthi |
| `khitan_small` | `KHS` | `local` | no | Khitan Small Script |
| `pahlavi_parthian` | `PAR` | `local` | no | Inscriptional Parthian |
| `pahlavi_inscriptional` | `PAH` | `local` | no | Inscriptional Pahlavi |
| `pahlavi_psalter` | `PSP` | `local` | no | Psalter Pahlavi |
| `avestan` | `AV` | `local` | no | Avestan |
| `manichaean` | `MA` | `local` | no | Manichaean |
| `phoenician` | `PH` | `local` | no | Phoenician |
| `samaritan` | `SM` | `local` | no | Samaritan |
| `sogdian` | `SG` | `local` | no | Sogdian |
| `sogdian_old` | `SGO` | `local` | no | Old Sogdian |
| `chinese_simplified` | `SC` | `local` | no | Simplified Chinese |
| `chinese_traditional` | `TC` | `local` | no | Traditional Chinese |
| `japanese` | `JP` | `local` | yes | Japanese; global uses the IMPE CJK font channels |
| `wenjin` | `WJ` | `local` | yes | WenJin Mincho with P0 primary and P2/P3 IMPE fallback |
| `shanggu` | `-` | `global` | yes | Global CJK family for Han text |
| `sim` | `-` | `global` | yes | Windows CJK family |
| `korean` | `KR` | `local` | no | Korean |
| `tangut` | `TG` | `local` | no | Tangut |
| `mongolian` | `MO` | `local` | no | Mongolian |
| `mongolian_baiti` | `MOb` | `local` | no | Mongolian Baiti |
| `manchu` | `MC` | `local` | no | Manchu |
| `segoe` | `SEG` | `local` | no | Segoe UI Historic |
| `thai` | `TH` | `local` | no | Thai |
| `turkic` | `OT` | `local` | no | Old Turkic |
| `uyghur` | `UY` | `local` | no | Old Uyghur |
| `vietnamese_quocngu` | `VI` | `local` | no | Vietnamese Quoc Ngu |
| `vietnamese_hannom` | `HN` | `local` | no | Vietnamese Han-Nom |

For the current Arabic-script split:
- `arabic` uses Naskh for regular/bold, Ruqaa for italic/bolditalic, Noto Sans Arabic for `sans` / `sansbold`, and Noto Kufi Arabic for `sansitalic` / `sansbolditalic`.
- `urdu` keeps Nastaliq as its dedicated local family.

Families with a local command marker expose a local command; `-` marks a
global family in the current catalog.

## Family Mapping Notes

This section lists families with specialized internal mapping. Simple families use the usual `regular` / `bold` / `italic` / `bolditalic` files.

- `shanggu`
  This global Han/CJK family covers the main Han text channels used in Chinese-facing layouts.
- `sim`
  This Windows-side global CJK fallback family serves as a global Han/CJK binding.
- `times`
  Uses a mixed Windows font bundle:
  `regular` / `bold` / `italic` / `bolditalic` come from Times New Roman,
  `sans*` comes from Arial,
  and `mono*` comes from Consolas.
- `arabic`
  Uses Naskh for `regular` / `bold`, Ruqaa for `italic` / `bolditalic`, Noto Sans Arabic for `sans` / `sansbold`, and Noto Kufi Arabic for `sansitalic` / `sansbolditalic`. Local faces cover the text and sans channels.
- `urdu`
  Keeps Nastaliq as the dedicated local Urdu family; `arabic` uses its separate Naskh/Ruqaa mapping.
- `egyptian`
  `\UseFonts{egyptian}` selects the catalog font. Each contiguous run or entire
  `\IMPEEgyptianText{...}` argument selects one grammar. Initial U+13430,
  13431, 13436, 13432–13435 or 13439–1343B selects binary prefix vertical,
  horizontal, overlay or insertion respectively. Signs and opening delimiters
  start EHFC. Ordinary spaces and punctuation end automatic runs. Polish
  excludes EHFC segment delimiters. Paired enclosures inherit the selected
  grammar. Variation, mirror and damage suffixes keep their scope. Each PDF
  quadrat retains its original text. Wrap macro-built sequences in the explicit command.
- `khitan_small`
  `\KHS{...}` renders native stacked clusters through Lua by default, including
  Type B clusters using U+16FE4 KHITAN SMALL SCRIPT FILLER. The existing
  Load `\UseFonts{egyptian,khitan_small}` with a Khitan font file available;
  \Font{khitan_small}{...} selects the same renderer.

## Local Font Library and Distribution

The Git repository contains source and documentation. Local font binaries can
be placed in `assets/fonts/` and selected using `impe.local.tex` or
`\SetCatalogFontRoot{...}`. The Full build checks every [approved path](../font_licenses/approved-public-fonts.txt)
against its recorded SHA-256 digest. It can obtain Libertinus from TeX Live.
Missing or changed files stop packaging.

Core archives rely on installed TeX Live or system fonts and user
font directories. See [third-party font licenses](../font_licenses/README.md).

## External Font Resolution

Installed fonts are resolved through fontspec and the TeX font system after
the local-file search. For example, `cmu` uses the installed Computer Modern
Unicode fonts ([project page](https://cm-unicode.sourceforge.io/)).

## Fallback Behavior

IMPE LaTeX System supports two fallback modes for font declarations:

- `strict`
  Unresolved fonts are treated as errors.
- `soft`
  Unresolved fonts emit a warning and fall back to LaTeX default families.

The current default is `soft`.

In `soft` mode:

- local font commands fall back to LaTeX defaults such as `\rmfamily`, `\sffamily`, and `\ttfamily`
- global declarations preserve the current LaTeX defaults for unresolved target fonts

This preserves compilation while recording the unresolved-font state in the log.

## Layout and Special Modules

The catalog distinguishes font shaping, built-in layout routes and specialized
TeX modules:

- `script`, `language`, and `features` are standard fontspec shaping fields
- `layout = vertical` selects the built-in vertical layout route in
  `core/fonts/impe-fonts-interface.tex`
- `verticalstrategy`, `verticalrotation`, `verticalorigin`, and
  `verticaltopcorrection` are parameters for `layout = vertical`
- `specialmodule = pahlavi`, `specialmodule = khitan_small`, and
  `specialmodule = mlmodern` import
  script-specific support modules from `modules/fonts/`
- custom extension modules are also expressed through
  `specialmodule = <custom_module_name>`

This means:

- dispatch is managed by the font interface
- ordinary shaping is handled by fontspec options assembled from `script`,
  `language`, and `features`
- built-in vertical capabilities are handled inside `core/fonts/impe-fonts-interface.tex`
- script-specific or user-provided TeX logic resides under
  `modules/fonts/`
- Pahlavi special handling attaches to the families that need
  it, such as `pahlavi_psalter`; Parthian and Inscriptional Pahlavi remain
  standard fontspec registrations when RawFeature is sufficient

## Mongolian Local Mapping and Redistribution

The `mongolian` local family currently uses:

- `regular = mnglwhiteotf.ttf`
- `italic = mnglwritingotf.ttf`
- `bold = mngltitleotf.ttf`
- `bolditalic = mnglartotf.ttf`
- `sans = NotoSansMongolian-Regular.ttf`

`MO` remains the ordinary linear Mongolian local command, while `MOv` is the vertical variant built on top of the same local family.

The `manchu` family follows the same vertical model:

- `MC` is the ordinary linear command
- `MCv` is the vertical variant

The `uyghur` family also uses the vertical route:

- `UY` is horizontal RTL
- `UYv` is the vertical left-to-right variant

Additional Mongolian-family registrations for local use:

- `mongolian_baiti` provides `\MOb`
  - `regular = monbaiti.ttf`
  - Microsoft font for local use
- `segoe` provides `\SEG`
  - `regular = seguihis.ttf`
  - Microsoft font for local use

Important redistribution note:

- the four `mngl*.ttf` files above are kept for local use; public `full` packaging uses fonts with confirmed redistribution terms
- their redistribution status awaits confirmation for public bundling
- users who need them should obtain them from the original source themselves:
  http://www.mongolfont.com/cn/font/index.html
- `assets/fonts/mongolian_baiti/monbaiti.ttf` is a Microsoft font reserved for local use; the public `full` release uses fonts with confirmed redistribution terms
  - reference:
    https://learn.microsoft.com/zh-tw/typography/font-list/mongolian-baiti
- `assets/fonts/segoe/seguihis.ttf` is a Microsoft font reserved for local use; the public `full` release uses fonts with confirmed redistribution terms
  - reference:
    https://learn.microsoft.com/en-us/typography/font-list/segoe-ui-historic

## Syriac Local Mapping

The `syriac` family uses:

- `regular = SyrCOMEdessa.otf`
- `bold = SyrCOMMidyat.otf`
- `italic = SyrCOMJerusalem.otf`
- `bolditalic = SyrCOMJerusalemBold.otf`
- `sans = NotoSansSyriac-Regular.ttf`
- `sansbold = NotoSansSyriac-Bold.ttf`
- `sansitalic = NotoSansSyriacWestern-Regular.ttf`
- `sansbolditalic = NotoSansSyriacWestern-Bold.ttf`

The `syriac_eastern` family uses:

- `regular = SyrCOMAdiabene.otf`
- `bold = SyrCOMCtesiphon.otf`
- `italic = SyrCOMJerusalem.otf`
- `bolditalic = SyrCOMJerusalemBold.otf`
- `sans = NotoSansSyriacEastern-Regular.ttf`
- `sansbold = NotoSansSyriacEastern-Bold.ttf`
- `sansitalic = NotoSansSyriacWestern-Regular.ttf`
- `sansbolditalic = NotoSansSyriacWestern-Bold.ttf`

The bundled `SyrCOM*.otf` files now have their license text stored under `font_licenses/`.

## Audit Surface

The canonical public font audit is
`manual/showcase/impe-showcase.tex`. Focused automated checks live under
`tests/`.
