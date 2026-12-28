# Changelog

[繁體中文](CHANGELOG.md) · [Subsequent changes](CHANGELOG.unreleased-en.md)

## [2.0.0] - Release date pending

### Compilation and composition

- Sanskrit in Devanagari can break between orthographic syllables without a visible hyphen. The optional TeX Live package `hyphen-sanskrit` supplies the patterns. Documents still compile without them.
- LuaLaTeX runs the former XSR parsing, stack composition and image handling inside IMPE. Ordinary builds use `lualatex` or `latexmk -lualatex` without a Python launcher, external renderer or unrestricted shell escape.
- Egyptian text accepts EHFC or prefix notation per complete sequence. Khitan Small Script stacks work in running text and `\KHS`. ActualText preserves stack input alongside ordinary ToUnicode mappings. The router handles variation selectors, directional runs, numbers and punctuation. Mongolian, Manchu and Old Uyghur retain local vertical commands.
- The `glyphs` feature draws supported SVG paths natively and accepts PNG, JPEG and PDF. Register, scale, trim and raise inline images with `\IMPEGlyph`. Control breaks between them with `\IMPEGlyphSetup`.

### Fonts and startup

- Routing uses Unicode ranges and scope before shaping. The catalog retains 59 presets, 69 Writing Profiles and 85 resource aliases. CJK fallback searches eight combinations of family, weight and shape with separate Chinese, Japanese and Korean pools.
- All four classes use Libertinus for Latin text. Chinese mode adds Shanggu with WenJin fallback. LXGW WenKai TC Regular and Medium supply italic and bold italic. A gap in Kai coverage switches the affected Chinese emphasis span to 95% upright, preserving bold.
- Routed faces resolve on demand and local families are created on first selection. A shared preamble can activate unused scripts. Required stack fonts are checked on use.
- In the Windows Latin probe with 57 compatible presets, engine font count fell from 335 to 26 and sampled peak memory from about 2223 to 180 MiB. A separate 30-preset latexmk build took 11.285 seconds before and 6.064 after. Host load and caches varied, so the timing includes environmental effects. See the [protocol and samples](docs/migration/lazy-loading-en.md).

### Installation, migration and limits

- Full verifies 144 approved font files. Core uses external fonts. Both include Windows and POSIX installers. Windows can configure LaTeX Workshop with an optional Python helper.
- Retired entry points include old classes, layout snapshots, selected table, figure and terminology helpers and the external XSR workflow. See the [1.x migration guide](docs/MIGRATING-en.md) for replacements.
- Automatic glyph fallback covers CJK. Vertical commands rotate inline word boxes and the SVG reader supports a subset of SVG. Bidirectional copy order can depend on the PDF viewer.

# Earlier versions and development history

## [1.1.5] - tagged development snapshot, no GitHub Release

* Bundle XSR 1.6 with sequence-wide Polish or EHFC input and preserved PDF source text.
* Add scoped `\IMPEGlyphSetup{breakable=true}` and per-use flow, including trimmed glyphs. Accept inert SVG descriptions.
* Diagnose missing renderer fonts and requests that change after collection. Avoid retries based on stale logs.

## [1.1.4] - tagged development snapshot, no GitHub Release

* Adjusted nested Chinese lists, contents indentation and preamble overrides.

## [1.1.3] - tagged development snapshot, no GitHub Release

* Improved paragraph direction inheritance, isolated list labels, Unicode bidi handling and xeCJK punctuation callbacks.

## [1.1.2] - tagged development snapshot, no GitHub Release

* Integrated XSR collect/batch and latexmk with standalone installation and opt-in editor support.

## [1.1.1] - 2026-10-22 (tagged development snapshot, no GitHub Release)

* Preserve existing `\\IMPEGlyph` scale/raise/trim options while accepting a literal asset path for first-use label registration (`\\IMPEGlyph[path]{label}` or `file=...`).
* Offer opt-in LaTeX Workshop integration during Windows installation, with an XSR-enabled XeLaTeX recipe and project-directory compilation.
* Vendor XSR 1.4 to fix inline scale validation in expl3 (invalid range endpoint warning).
* Track shell-escape-free automatic preprocessing separately in issue #54; this snapshot still requires an authorized rendering workflow.

## [1.1.0] - 2026-10-12

Public release of IMPE LaTeX System 1.1.0, with synchronized English, German and Traditional Chinese documentation and a canonical Showcase. The release builder compiles the Showcase and manuals from their sources and packages the resulting PDFs.

* Keep the 1.0.5 Writing Profiles and style matrix, 1.0.6 publication layouts and legacy override, 1.0.7 native-first indexing, and 1.0.8 XSR 1.1 Unicode extraction as the supported 1.1.0 baseline.
* Add regression coverage for footnote/minipage handling and all six public starter templates.
* Require an explicit reviewed font allowlist for public full archives; unapproved binaries are excluded by default.
* Compile the canonical Showcase once for every release build, embed that newly built PDF in all three manuals, and verify independently reproduced manual PDFs.
* Vendor XSR 1.3 with ordinary Khitan word spacing and centered mixed-height stacks, retaining the 1.2 host-paragraph alignment and 1.1 Unicode extraction behavior.
* Harmonize current technical Markdown with the implementation and remove a stale direction-version error message.
* Use `zh` as the Chinese manual distribution language ID (`manual/zh/impe-manual-zh.tex`); retain Traditional Chinese contents and the public `lang=zh` class option.
* Restore Madrid with a 4:3 canvas as the default for English and Chinese Beamer; keep explicit native aspect ratios and the optional 1.0.6 minimalist layout.
* Expand all six starter templates into substantial documents and update their PDF regression expectations.
* Normalize Chinese writing-system, font and typography terminology, including official font names and the untranslated term *shaping*.
* Keep the Showcase's original pages and page numbers when embedding it into any manual, suppressing the host manual's page style; update regression assertions accordingly.

## [1.0.8] - 2026-10-11 (tagged development snapshot, no GitHub Release)

Internal source snapshot for Unicode extraction integrity (#12). No GitHub Release
or tag is created by this preparation; manuals, Showcase and tracked PDFs remain
deferred until formal publication.

### PDF text extraction
* Update the pinned bundled XSR runtime to 1.1. Egyptian quadrats and Khitan
  clusters carry their original Unicode source, including EHFC, KHSF, variation
  selectors and separators, as atomic PDF \`/ActualText\` spans.
* Keep TeX's native \`ToUnicode\` behavior for ordinary multilingual text.
  Add actual PDF extraction checks for Latin, Greek, Cyrillic, Han and Thai
  using publicly available TeX Live fonts.
* Do not intercept math, tables, indexing, user-defined commands or arbitrary
  artwork; no new public API and no invisible duplicate text layer.
* Preserve XSR geometry and existing IMPE 1.x interfaces; record reader-specific
  \`/ActualText\` limitations instead of promising universal copy behavior.

## [1.0.7] - 2026-10-11 (tagged development snapshot, no GitHub Release)

Internal source snapshot for the native-first Index refactor (#20, PR #26). This is a source-version milestone only: no GitHub Release, CTAN publication or bundled release archives. The manuals, Showcase and their tracked PDFs remain deferred to the next public publication pass.

### Native indexing and interoperability
* Recommend the established `imakeidx` public interfaces: `\index`, `\makeindex`, and `\printindex`, with `xindy` for IMPE's default index. Do not invent or expand an IMPE-specific term/index language.
* Preserve precise occurrence-level PDF destinations for ordinary entries in the IMPE-created default index, including duplicate page labels and multiple occurrences on one physical page. The adapter shares the document-wide Hyperlinks destination allocator.
* Delegate advanced `|...` encapsulations, index ranges, `see`/`seealso` cross-references and named indexes to native `imakeidx` syntax and indexing backends; these retain native hyperlink behavior rather than a universal occurrence-level guarantee.
* Respect already-loaded `imakeidx` and an existing user-declared default index, including its native indexing command and backend. Keep `glossaries-extra` separate and optional.

### Compatibility and verification
* Move the existing `\Term` implementation into a compatibility-only module, retaining all historical syntax, formatting and first-occurrence indexing behavior. Retain `\IndexTitle`.
* Add preloaded MakeIndex, named `xindy` indexes and generated PDF index link regressions; full Linux/Windows CI passes, including XSR and CJK cases.
* Synchronize VERSION, all canonical and compatibility class/package metadata, bilingual changelogs, READMEs and maintained technical docs. Do not modify manuals or Showcase sources/PDFs. Tagging is left to the maintainer.

## [1.0.6] - 2026-10-11 (tagged development snapshot, no GitHub Release)

Internal source snapshot for the publication-first Layout redesign (#22, PR #25). This is a versioned source milestone, not a formal CTAN/GitHub distribution. The English, German and Traditional Chinese manuals and canonical Showcase (TeX and tracked PDFs) remain at their previously published editions pending a future publication pass.

### Layout defaults
* Book (`impebook`, `lang=en`/`zh`): ISO B5 (176 × 250 mm), 19 mm inner / 31 mm outer / 3 mm binding offset and 22 mm top / 32 mm bottom margins; publication-oriented body sizes, heading scale and paragraph rhythm. Even/odd running heads and centered footer page numbers, including chapter openings; intentionally blank pages remain empty.
* Article (`impeart`): A4 with 29 mm side, 28 mm top and 32 mm bottom margins; no default running head, centered footer number, language-calibrated typography.
* Report (`impereport`): independent A4 presets instead of the article defaults, 31 mm left / 29 mm right / 29 mm top / 34 mm bottom; report running head and centered footer number.
* Beamer (`impebeamer`): clean academic theme and 16:9 default. An explicit native `aspectratio` option remains authoritative.
* English and Chinese text use distinct type sizes, baseline skips, heading sizes, paragraph indents and paragraph spacing. Explicit native class font-size options remain available.

### API and compatibility
* Added `\UseLegacyLayout` (preamble-only): automatically restores the 1.0.5 layout profile matching the active class and `lang`, including historical geometry, body and footnote sizing, heading styles, line stretch, running heads, chapter-opening page styles, and Beamer Madrid/4:3 defaults where no explicit aspect ratio was chosen.
* Preserved the existing `\LayoutSetup`, `\LayoutSet`, `LayoutScope`, `\UseLayout`, `\HeaderStyle`, class options and legacy component IDs. Previously valid public API retains its meaning; visual PDF appearance and pagination may evolve between source versions.
* IMPE continues to load `geometry` and `fancyhdr` for paper layouts. Native `\geometry`, `\fancyhead`/`\fancyfoot` and other user overrides issued after the selected preset take precedence; Beamer uses its native customization APIs. Legacy restoration does not guarantee byte-identical historical PDFs.

### Validation and publication status
* Added publication geometry/typography and full legacy-profile regressions for the four classes, both languages, Beamer explicit aspect ratios, native geometry overrides and `_zh` aliases. GitHub Actions validates on Linux and Windows.
* Synchronized the bilingual `docs/` subsystem references, READMEs, class/package metadata and VERSION. No changes to manual/Showcase sources or PDFs, no new Git tag, GitHub Release or formal distribution packaging validation in this source-preparation step.
## [1.0.5] - 2026-10-11 (tagged development snapshot, no GitHub Release)

Internal source snapshot for the font/writing overhaul in merged PR #23; not yet a formal distribution release. Manuals and canonical showcase (both sources and tracked PDFs) intentionally remain on their previously published edition until formal publication.

### Added
* Split font selection into Unicode 18.0.0 blocks (353 official blocks), 69 curated Writing Profiles, separately named font resources/packs (85 aliases), and backward-compatible presets for all 59 legacy registered families. A resource override preserves its Writing Profile's behavior.
* Introduced \UseWriting{[pack,options]profile}, \DeclareWriting{name}{configuration}, \Font{name}[overrides]{text} and \Writing{configuration}{text}. Preserved existing \UseFont modes, local shortcuts, vertical/XSR renderers and registered font resources.
* Added native xeCJK CJK-only missing-glyph fallback respecting the eight-coordinate Serif/Sans × Regular/Bold × Upright/Italic style matrix, including glyph-coverage checks within the current resource, matching-profile priority, late font registrations, cache refresh and deduplicated warnings.

### Compatibility and limitations
* Kept 1.x legacy interfaces and explicit local override priority. General non-CJK missing-glyph fallback is intentionally out of scope.
* New Writing Profile coverage does not yet implement an independent overlapping Unicode-range arbitration engine; true page-wide vertical writing is tracked separately.

### Validation
* Linux and Windows XeLaTeX regressions, XSR integration and direct PDF glyph-font inspections cover matrix rank selection, in-run face changes and registration-time updates.
* Complete manual/showcase refresh, tracked PDF rebuild and formal distribution packaging validation are **deferred to the future publication step**. No Tag or GitHub Release is created as part of this source preparation.

## [1.0.4] - 2026-10-09 (tagged development snapshot, no GitHub Release)

Versioned feature API maintenance; source remains compatible with documented IMPE 1.x interfaces. No tag or GitHub Release is created by this change.

### Changed
* #17: Updated the bundled XSR runtime from 0.10 to 1.0 and made the installer derive version information from the bundled XSR instead of hard-coded 0.10.
* #9: Promoted native LaTeX package interfaces for `tables` and `image` (as already practiced by `drawing`), retaining all previous convenience table, image, and multi-panel commands/environments for compatibility; `lists_envs` and `ExampleBlock` are now documented as compatibility-only.
* Table defaults now apply when the feature is selected rather than resetting users' preamble values at begin-document. The image search paths extend existing user paths rather than overwriting them.
* Added `\SetInlineMathStyle{text|display}` to opt out of or restore the established inline `\displaystyle` preference.
* Preloaded `biblatex` styles and name delimiters are preserved with a warning rather than silently changed; legacy IMPE-managed citation rendering remains available.
* Hyperlinks retain native reference type prefixes with monotonic unique destinations (including `\autoref`), preserve explicitly named `\MakeLinkTarget*` destinations, keep Beamer's native overlay footnote syntax, and no longer clear user-supplied PDF metadata.
* Confined per-panel image sizing to each panel so it does not affect subsequent panels. All legacy panel syntax remains available.

### Testing
* Added dedicated feature/legacy wrapper, preloaded biblatex, native reference and Beamer overlay compatibility regressions.

## [1.0.3] - 2026-10-09 (tagged development snapshot, no GitHub Release)

Versioned source snapshot prepared; Git tags, GitHub Releases and CTAN publication are independent optional steps.

### Added
* #8: Added the independent `glyphs` feature for inline registered image glyphs through XSR, with scaling, baseline alignment, optional trimming, and descriptive/linear metadata kept separate from PDF rendering.
* Registered Egyptian Hieroglyphs and Khitan Small Script as normal font families with Noto defaults. XSR 0.10 supports direct Unicode runs and two-dimensional composition while preserving explicit linear/stack commands.

### Changed
* #10: Removed the obsolete externalized TeX subdocument/PDF-reinsertion pipeline and its unused commands, registry, packaging and tests.
* Bundled pinned XSR 0.10 TeX/Python sources in the checkout and core/full/CTAN source archives. The IMPE installer installs XSR into a private Python environment instead of altering global Python packages.
* Integrated upstream XSR 0.10 shell output-directory repair (`f62677aeb2b5cc082efb1bec6f4c13b8bed965d6`).

### Testing
* Extended Linux and Windows CI for direct mixed-script Unicode, isolated glyphs, vendored source integrity, `-output-directory` rendering and isolated installed IMPE/XSR execution.

## [1.0.2] - 2026-10-05 (tagged development snapshot, no GitHub Release)

Versioned repository state. GitHub Release and CTAN publication remain separate
optional steps; XSR integration is planned for a later version.

* #5: Centralized monotonic hyperlink destinations for headings, TOC and bidirectional footnotes. Indexed term page numbers now link to recorded occurrences through xindy locations, including repeated visible page numbers.
* #6: Resolve every registered face from its bundled file first, then TeX Live/system lookup, followed by existing strict/soft fallback. Core installs use installed fonts directly.
* #7: Added `\Font{id}{content}` through the existing registered local command path, preserving routing overrides and script behavior. `\UseFont` and family-specific commands retain their meanings.
* #4: Added `drawing`, exposing TikZ/PGF, pgfplots and forest through their native syntax.
* Added runtime font, drawing and PDF index-link regressions, plus bilingual documentation.

## [1.0.1] - 2026-09-29

### Added

* Added a compact engine/platform support matrix covering XeLaTeX, backend-specific engine use, TeX Live 2026, and CI status for Windows, Linux, and macOS.
* Added an API and compatibility policy distinguishing the canonical public API, deprecated and internal interfaces, and the supported legacy `next*` boundary.
* Added a concise bilingual extension guide for catalog-first font, script, layout, and feature additions.

### Changed

* Adopted `impe-framework` as the CTAN archive and root-directory id while retaining the IMPE project name, canonical `impe*` runtime namespace, and existing TEXMF namespace.
* CTAN now carries canonical `impe*` entries; the repository and full/core distributions retain and test the legacy `next*` compatibility entries.
* Renamed the manual tree from `doc/` to `manual/`, moved the canonical showcase to `manual/showcase/`, and included its source, PDF, and bibliography in CTAN.
* Converted current manuals, templates, and maintained tests to canonical `impe*` entries, with an automated guard allowing legacy entries in the compatibility fixture and the separately maintained `papers/` tree.
* Retired the tracked `examples/` scratch tree, moved its distinct hyperlink-anchor and Libertinus-math cases into the regression suite, and kept examples out of release packages.
* Synchronized and tightened the English and Traditional Chinese README and subsystem references, corrected implementation details, and updated all current package/class metadata to v1.0.1 dated 2026-09-29.
* Made release regressions derive archive and standalone-document filenames from `VERSION`, and retained deterministic CTAN and manual construction.

## [1.0.0] - 2026-09-24

### Added

* Added canonical `impe`, `impeart`, `impebook`, `impereport`, and `impebeamer` public entry points, including `_zh` class variants.
* Added the CTAN-oriented `impe.zip` release target alongside the existing full and core archives.
* Added authoritative German, English, and Traditional Chinese manuals under `doc/de/`, `doc/en/`, and `doc/zh-tw/`, each with a public-API quick reference, the complete canonical showcase, and a reproducible tracked PDF.
* Added regression coverage for canonical and legacy entry points, font-mode aliases, namespaced runtime files, release construction, manual resources, local-font precedence, routing scalability, and Thai line breaking.
* Added Windows and Linux GitHub Actions CI using a public TeX Live font fixture, including release, installation, migration, manual, and reproducibility checks.

### Changed

* Converted all `next*` package and class entry points into supported compatibility wrappers around the canonical `impe*` implementation.
* Namespaced distributable runtime TeX filenames with an `impe-` prefix for distinct names in shared TeX trees.
* Defined IMPE as Integrated Multilingual Publishing Environment while retaining `IMPE LaTeX System` as the formal project name.
* Clarified the separation between the Git checkout, the local `assets/fonts/` library, and the full, core, and CTAN-oriented distributions.
* Changed `impe.zip` to contain one top-level `impe/` directory and moved the canonical installer destination to `tex/latex/impe/`, with managed legacy-install cleanup.
* Replaced the Windows PowerShell externalized renderer with a portable TeXLua helper that resolves engines from `PATH`.
* Changed the canonical manual engine from pdfLaTeX to XeLaTeX while preserving byte-for-byte reproducible PDF and CTAN builds.
* Made Git tags and GitHub Releases the historical archive for source snapshots and versioned manual/showcase assets.

### Fixed

* Made `\UseLocalFont` and `\UseLocalFonts` request local mode explicitly while keeping mode-free `\UseFont`, `\UseFonts`, and the `fonts` template key automatic.
* Added a neutral fallback for the optional LaTeX tagged-math positioning hook, keeping title/tabular paths compatible with the TeX Live 2026 tools bundle.
* Made the repository manual build use a deterministic repository-shaped staging tree, the checkout's own runtime, the root `VERSION`, and one canonical `_showcase/main.pdf` resource.
* Made the manual builder discover canonical language sources automatically and build them in a deterministic repository-shaped staging tree; the English and Traditional Chinese editions also retain direct source-directory XeLaTeX/latexmk builds.
* Made explicit local font commands take precedence over automatic Unicode-range routing for the duration of their scope, with normal routing restored afterward.
* Replaced fixed 4096-class transition generation with sparse generation over allocated XeTeX intercharacter classes, including a begin-document backfill for classes allocated later, and corrected same-owner comparison so adjacent blocks keep one shaping run.
* Added Thai dictionary line breaking through XeTeX's ICU `th_TH` locale when the Thai family is loaded.
* Made v0.1.3 migration remove the exact historical generic runtime paths while preserving unknown top-level and nested user content and migrating recognized local overrides.

## [0.1.3] - 2026-08-29

### Added

* Added Unicode-range global font routing and reusable range profiles for script-specific font ownership, including range-limited routes for complex and multilingual text.
* Added the `headers` feature with running-head support and `\HeaderTitle{...}` for an explicit short header title.
* Added Tibetan inline/global break behavior that permits breaks after tsheg separators before Tibetan letters or signs and keeps Tibetan punctuation with the preceding text.
* Added explicit math font selection with `\UseMathFont{...}` and added `mlmodern` as a registry-backed legacy font route.
* Added hyperlink improvements for repeated heading numbers, reverse heading-to-TOC navigation, and bidirectional footnote-marker links.

### Changed

* Consolidated WenJin Mincho into the `wenjin` family and `\WJ{...}` local command, with Plane 0 / 2 / 3 handled through the CJK fallback chain.
* Refined CJK routing so shared Han ideographs remain on the document's Chinese/CJK font when Japanese, Korean, or Vietnamese Han-Nom families are loaded; language-specific Han forms remain available through `\JP`, `\KR`, and `\HN`.
* Refined CJK and Unicode-range fallback behavior, including Japanese global CJK routing and improved fallback handling for extended Han coverage.
* Updated the Libertinus catalog route to use TeX Live OTF family names and include mono; text-family loading now uses fontspec's `no-math`, preserving Computer Modern math by default and selecting Libertinus Math through `\UseMathFont{libertinus}`.
* Refined paper-layout defaults, two-sided page handling, Chinese UI section numbering, table-of-contents spacing, caption labels, and starred-heading TOC behavior.
* Made numbered paper-layout TOC entries, including chapters and nested sections, expand their number boxes to the natural label width while preserving a stable gap.
* Made index sort keys and descriptions optional, localized the default parentheses, and changed the default index title to the localized standard `\indexname`.
* Refined citation formatting so author lists use `&` as the final-name delimiter, and improved table environment handling and landscape-table support.
* Relaxed TeX badness defaults to reduce noisy overfull/underfull diagnostics and refined quote spacing in the English document layout.

### Fixed

* Fixed range transitions so adjacent Unicode blocks owned by the same font family preserve a shaping run, including Old Hangul clusters across Hangul Jamo and Jamo Extended blocks.
* Fixed WenJin fallback behavior so it follows the active Shanggu/CJK main-font route correctly.

## [0.1.2] - 2026-04-28

### Added
- Registered WenJin Mincho Plane 0 / 2 / 3 as local commands `\WJA`, `\WJB`, and `\WJC`.
- Generated `IMPE-LaTeX-System-v0.1.2-full.zip` and `IMPE-LaTeX-System-v0.1.2-core.zip`.

### Fixed
- Preserved explicit user `\date{...}` values in Chinese UI wrappers; the localized date remains the default.

## [0.1.1] - 2026-03-20

### Added
- Added `CHANGELOG-en.md` to track project release history.
- Added auxiliary cleanup scripts:
  - `scripts/clean_aux.ps1`
  - `scripts/clean_aux.bat`
- Added new registered font families and related catalog/debug coverage updates, including `gentium`, `charis`, and `nabataean`.

### Changed
- Switched installation from full-directory replacement to differential update.
- Updated Arabic font mapping so `arabic` uses Ruqaa for italic channels, while Nastaliq remains dedicated to `urdu`.
- Improved repo-local path resolution for font and system loading.
- Unified feature catalog loading into a single source.
- Expanded font documentation to include registered family listings and mapping notes.

### Fixed
- Fixed installed-mode Chinese wrapper and internal UI loading.
- Fixed local font style propagation so outer italic styling is preserved in commands such as `\textit{\AR{...}}`.
- Fixed multi-paragraph RTL local command handling.
- Fixed Korean local spacing preservation for families marked with `preservespaces = true`.
- Fixed several installed/repo-local path issues exposed by debug examples and external documents.

## [0.1.0] - 2026-03-19

### Added
- Initial public release of IMPE LaTeX System.
- Modular LaTeX template system structure with `core`, `catalog`, `modules`, `package`, `scripts`, `docs`, `examples`, and `templates`.
- Full/core release packaging.
- Bilingual project documentation.
- Third-party font license documentation.

### Notes
- `v0.1.0` is the first public baseline release.
