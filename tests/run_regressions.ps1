param(
    [switch]$SkipRelease,
    [switch]$SkipManualBuilds,
    [switch]$PublicFonts
)

$ErrorActionPreference = "Stop"
$TestRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $TestRoot
$BuildRoot = Join-Path $TestRoot "build-lua"
$VersionFile = Join-Path $RepoRoot "VERSION"
$Version = (Get-Content -LiteralPath $VersionFile -Raw -Encoding UTF8).Trim()
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "VERSION must contain a semantic release version: $Version"
}
$ChangelogText = Get-Content -LiteralPath (Join-Path $RepoRoot "CHANGELOG.md") -Raw -Encoding UTF8
$translated = Get-Content -LiteralPath (Join-Path $RepoRoot 'CHANGELOG-en.md') -Raw -Encoding UTF8
$heading = '(?m)^## \[(\d+\.\d+\.\d+)\]'
$versions = @([regex]::Matches($ChangelogText, $heading) | ForEach-Object { $_.Groups[1].Value })
$translations = @([regex]::Matches($translated, $heading) | ForEach-Object { $_.Groups[1].Value })
if ($versions[0] -ne $Version -or ($versions -join ',') -ne ($translations -join ',')) {
    throw 'Changelog version headings must agree with VERSION and each other.'
}
$releaseHeadingPattern = "(?m)^## \[$([regex]::Escape($Version))\] - (?<date>\d{4}-\d{2}-\d{2})\r?$"
$releaseHeading = [regex]::Match($ChangelogText, $releaseHeadingPattern)
if ($releaseHeading.Success) {
    $ReleaseDateTeX = $releaseHeading.Groups["date"].Value.Replace('-', '/')
}
else {
    # A patch-only internal development version has no published release
    # heading. Validate the version/date stamped into the canonical package;
    # the public release builder retains the strict changelog requirement.
    $packageText = Get-Content -LiteralPath (Join-Path $RepoRoot "package/impe.sty") -Raw -Encoding UTF8
    $pattern = "\\ProvidesPackage\{impe\}\[(?<date>\d{4}/\d{2}/\d{2}) v$([regex]::Escape($Version))\b"
    $packageStamp = [regex]::Match($packageText, $pattern)
    if (-not $packageStamp.Success) {
        throw "Internal VERSION $Version has no matching canonical package metadata."
    }
    $ReleaseDateTeX = $packageStamp.Groups["date"].Value
    Write-Host "Internal development version ${Version}: formal changelog/release checks deferred."
}

# The internal source tag can precede formal manual/showcase publication.
# Keep all runtime, font, compatibility and manual-compilation regressions,
# but do not generate falsely versioned public ZIP/PDF assets from an older
# showcase edition. The actual release builder retains its strict version
# gate, and release checks resume automatically after documentation catches up.
# Public-font fixtures intentionally lack the private font library needed for
# canonical Showcase/archive builds. CI must validate runtime/templates only.
$RunFormalReleaseChecks = -not $SkipRelease -and -not $PublicFonts -and $releaseHeading.Success
$ShowcaseSourceForRelease = Join-Path $RepoRoot 'manual/showcase/impe-showcase.tex'
if (-not (Test-Path -LiteralPath $ShowcaseSourceForRelease)) {
    throw "Required canonical showcase source is missing: $ShowcaseSourceForRelease"
}
if ($RunFormalReleaseChecks) {
    $showcaseReleaseSource = Get-Content -LiteralPath $ShowcaseSourceForRelease -Raw -Encoding UTF8
    if (-not $showcaseReleaseSource.Contains("\date{v$Version}")) {
        Write-Warning "Release packaging checks deferred: showcase/manual publication has not yet been synchronized with internal VERSION $Version. The release builder will still reject a version-mismatched showcase."
        $RunFormalReleaseChecks = $false
    }
}

if (Test-Path $BuildRoot) {
    if ([IO.Path]::GetFullPath($BuildRoot) -ne [IO.Path]::GetFullPath((Join-Path $RepoRoot 'tests/build-lua'))) {
        throw "Unsafe regression build directory: $BuildRoot"
    }
    Remove-Item -Recurse -Force $BuildRoot
}
New-Item -ItemType Directory -Force -Path $BuildRoot | Out-Null

& python (Join-Path $TestRoot "prepare_cjk.py")
if ($LASTEXITCODE) { throw "CJK fixture preparation failed." }
$lualatex = Get-Command lualatex -ErrorAction Stop
$oldTexInputs = $env:TEXINPUTS
$texInputSeparator = [IO.Path]::PathSeparator
$portableRepoRoot = $RepoRoot.Replace([char]92, [char]47)
$testTexInputs = "$portableRepoRoot/package//$texInputSeparator$portableRepoRoot/$texInputSeparator"

if ($PublicFonts) {
    Write-Host "Preparing a CI-safe font fixture from TeX Live's Latin Modern font..."
    $kpsewhich = Get-Command kpsewhich -ErrorAction Stop
    $publicFontSource = (& $kpsewhich.Source "lmroman10-regular.otf").Trim()
    if (-not $publicFontSource -or -not (Test-Path -LiteralPath $publicFontSource)) {
        throw "TeX Live's lmroman10-regular.otf is required for the public-font fixture."
    }
    $publicThaiFontSource = & $kpsewhich.Source "Garuda.otf"
    if ($publicThaiFontSource) {
        $publicThaiFontSource = $publicThaiFontSource.Trim()
    }
    if (-not $publicThaiFontSource) {
        $localThaiFont = Join-Path $RepoRoot "assets/fonts/thai/NotoSerifThai-Regular.ttf"
        if (Test-Path -LiteralPath $localThaiFont) {
            $publicThaiFontSource = $localThaiFont
            Write-Warning "TeX Live's Garuda.otf is unavailable; using the local Thai font only for this local run."
        }
        else {
            throw "The public-font regression requires TeX Live package fonts-tlwg (Garuda.otf)."
        }
    }

    # Resolve real faces before staging any placeholders for routing probes.
    # Manual examples require real script coverage from the pinned downloads
    # or the corresponding local catalog files.
    $sources = @{
        "shanggu" = @("tests/build/NotoSerifCJKtc-Regular.otf", "assets/fonts/shanggu/ShangguSerif-Regular.ttf")
        "arabic" = @((& $kpsewhich.Source "Amiri-Regular.ttf"))
        "sanskrit" = @("tests/build/NotoSerifDevanagari.ttf", "assets/fonts/hindi/NotoSerifDevanagari-Regular.ttf")
        "mongolian" = @("tests/build/NotoSansMongolian.ttf", "assets/fonts/mongolian/NotoSansMongolian-Regular.ttf")
    }
    # The paired manual examples render these scripts in both panels.
    foreach ($id in @('chinese_simplified','chinese_traditional','japanese','korean')) {
        $sources[$id] = $sources['shanggu']
    }
    $sources['egyptian'] = @('assets/fonts/egyptian/NotoSansEgyptianHieroglyphs-Regular.ttf')
    $sources['khitan_small'] = @('assets/fonts/khitan_small/NotoSerifKhitanSmallScript-Regular.ttf')
    $examples = @{}
    foreach ($family in $sources.Keys) {
        $face = $sources[$family] | Where-Object { $_ } | ForEach-Object {
            if ([IO.Path]::IsPathRooted($_)) { $_ } else { Join-Path $RepoRoot $_ }
        } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
        if (!$face) {
            throw "Missing public manual font for $family. Check the CI font preparation step or local catalog. Candidates: $($sources[$family] -join ', ')"
        }
        $examples[$family] = $face
    }

    $publicFontRoot = Join-Path $BuildRoot "public-fonts"
    $publicInputRoot = Join-Path $BuildRoot "public-input"
    New-Item -ItemType Directory -Force -Path $publicFontRoot, $publicInputRoot | Out-Null

    $publicFontFamilies = @(
        "chinese_simplified", "chinese_traditional", "egyptian", "khitan_small",
        "cmu", "shanggu", "japanese", "mongolian", "korean", "sanskrit", "hindi", "armenian",
        "tamil", "georgian", "tibetan", "arabic", "aramaic", "hebrew",
        "syriac", "avestan", "phoenician", "samaritan", "sogdian", "thai",
        "coptic", "glagolitic", "runic", "cuneiform"
    )
    $catalogText = Get-Content -LiteralPath (Join-Path $RepoRoot "catalog/impe-fonts-catalog.tex") -Raw
    $familyBlocks = [regex]::Matches(
        $catalogText,
        '(?ms)\\FontRegisterFamily\{(?<body>.*?^\})'
    )
    foreach ($familyId in $publicFontFamilies) {
        $block = $familyBlocks | Where-Object {
            $_.Groups["body"].Value -match "(?m)^\s*id\s*=\s*$([regex]::Escape($familyId))\s*,"
        } | Select-Object -First 1
        if (-not $block) {
            throw "Public-font fixture could not find catalog family: $familyId"
        }

        $body = $block.Groups["body"].Value
        $paths = @([regex]::Matches(
            $body,
            '(?m)^\s*path\s*=\s*\\CatalogFontRoot(?:/(?<path>[^,]*?))?/\s*,'
        ) | ForEach-Object { $_.Groups["path"].Value.Trim('/') } | Sort-Object -Unique)
        if ($paths.Count -eq 0) {
            $paths = @('')
        }
        $fontNames = @([regex]::Matches(
            $body,
            '(?m)^\s*(?:regular|bold|italic|bolditalic|sans|sansbold|sansitalic|sansbolditalic|mono|monobold)\s*=\s*(?<name>[^,\r\n]+?)\s*,?\s*$'
        ) | ForEach-Object { $_.Groups["name"].Value.Trim() } | Sort-Object -Unique)
        if ($familyId -eq "shanggu") { $fontNames += "ZhuqueFangsong-Regular.ttf" }
        if ($fontNames.Count -eq 0) {
            throw "Public-font fixture found no font files for catalog family: $familyId"
        }

        foreach ($relativeDir in $paths) {
            $targetDir = if ($relativeDir) {
                Join-Path $publicFontRoot $relativeDir
            }
            else {
                $publicFontRoot
            }
            New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
            $familyFontSource = if ($familyId -eq "thai") { $publicThaiFontSource } else { $publicFontSource }
            if ($familyId -in @("shanggu", "japanese")) {
                $familyFontSource = $examples["shanggu"]
            }
            # Exercise real glyphs in the mixed-direction and shortcut probes.
            if ($familyId -in @("hindi", "sanskrit")) { $familyFontSource = $examples["sanskrit"] }
            if ($familyId -eq "hebrew") { $familyFontSource = (& $kpsewhich.Source "LibertinusSerif-Regular.otf").Trim() }
            if ($familyId -eq "arabic") { $familyFontSource = $examples["arabic"] }
            if ($familyId -in @("egyptian", "khitan_small", "mongolian")) {
                $familyFontSource = $examples[$familyId]
            }
            foreach ($fontName in $fontNames) {
                if ($familyId -eq "cmu") { $familyFontSource = (& $kpsewhich.Source $fontName).Trim() }
                Copy-Item -LiteralPath $familyFontSource -Destination (Join-Path $targetDir $fontName) -Force
            }
        }
    }

    # Real script coverage for verbatim examples in the manuals. Keep the
    # regression fonts above unchanged until after the ordinary PDF checks.
    $portablePublicFontRoot = $publicFontRoot.Replace([char]92, [char]47)
    Set-Content -LiteralPath (Join-Path $publicInputRoot "impe.local.tex") `
        -Encoding UTF8 `
        -Value "\SetCatalogFontRoot{$portablePublicFontRoot}"
    $portablePublicInputRoot = $publicInputRoot.Replace([char]92, [char]47)
    $testTexInputs = "$portablePublicInputRoot//$texInputSeparator$testTexInputs"
}
else {
    # The shared manual/common override is relative to a manual source directory.
    # Root-level regressions need their own absolute override so recursive
    # TEXINPUTS lookup cannot resolve that manual-only configuration first.
    $localFontRoot = Join-Path $RepoRoot "assets/fonts"
    if (-not (Test-Path -LiteralPath $localFontRoot)) {
        throw "Local-font regressions require $localFontRoot or the -PublicFonts fixture."
    }
    $localInputRoot = Join-Path $BuildRoot "local-input"
    New-Item -ItemType Directory -Force -Path $localInputRoot | Out-Null
    $portableLocalFontRoot = $localFontRoot.Replace([char]92, [char]47)
    Set-Content -LiteralPath (Join-Path $localInputRoot "impe.local.tex") `
        -Encoding UTF8 `
        -Value "\SetCatalogFontRoot{$portableLocalFontRoot}"
    $portableLocalInputRoot = $localInputRoot.Replace([char]92, [char]47)
    $testTexInputs = "$portableLocalInputRoot//$texInputSeparator$testTexInputs"
}

$env:TEXINPUTS = $testTexInputs

$bundleFixture = Join-Path $BuildRoot 'font-source-bundle'
New-Item -ItemType Directory -Force -Path $bundleFixture | Out-Null
Copy-Item -LiteralPath ((& kpsewhich lmsans10-regular.otf).Trim()) `
    -Destination (Join-Path $bundleFixture 'lmroman10-regular.otf')

try {
    $tests = @(
        "canonical-entry",
        "font-shortcuts",
        "font-mode-aliases",
        "rtl-writing-model",
        "rtl-auto-runs",
        "declared-bidi-lists",
        "declared-bidi-audit",
        "enumitem-list-widths",
        "zh-contents-article",
        "zh-contents-book",
        "zh-contents-article-plain",
        "zh-contents-book-plain",
        "bidi-engine-independence",
        "bidi-box-mixed",
        "bidi-paragraph",
        "bidi-table-native",
        "bidi-table",
        "bidi-table-beamer",
        "cjk-punctuation",
        "cjk-punctuation-beamer",
        "danda-linebreaking",
        "sanskrit-linebreaking",
        "sanskrit-scope",
        "sanskrit-writing",
        "sanskrit-beamer",
        "sanskrit-missing",
        "text-marks",
        "text-marks-beamer",
        "usewriting-api",
        "global-font-priority",
        "usewriting-local-first-use",
        "chinese-isolation",
        "fallback-native",
        "fallback-tangut-system",
        "fallback-precedence",
        "style-matrix",
        "fallback-profile-identity",
        "fallback-late-registration",
        "fallback-cjk-glyph-matrix",
        "fallback-wenjin",
        "vertical-wrapping",
        "local-font-override",
        "same-family-shaping",
        "routing-scalability",
        "thai-linebreaking",
        "hyperlink-anchors",
        "index-native-preloaded",
        "index-native-multiple",
        "font-sources-api",
        "lazy-fonts",
        "font-bundled-priority",
        "drawing",
        "libertinus-math",
        "inline-math",
        "longtable-links",
        "feature-api-compat",
        "layout-config",
        "layout-native-report",
        "layout-clean-en",
        "layout-clean-zh",
        "lang-option-zh",
        "layout-geometry-switch",
        "layout-publication-book-en",
        "layout-publication-book-zh",
        "layout-publication-article-en",
        "layout-publication-article-zh",
        "layout-publication-beamer",
        "layout-publication-beamer-43",
        "layout-publication-beamer-169",
        "layout-publication-beamer-zh",
        "layout-publication-native-geometry",
        "layout-publication-explicit-fontsize",
        "layout-publication-typography-article-zh-default",
        "layout-publication-typography-book-zh-default",
        "layout-publication-typography-article-zh-10",
        "layout-publication-typography-article-zh-11",
        "layout-publication-typography-article-zh-12",
        "layout-publication-typography-book-zh-11",
        "layout-publication-typography-book-zh-12",
        "layout-publication-typography-article-en-11",
        "layout-publication-typography-article-en-12",
        "layout-publication-typography-book-en-12",
        "citations-preloaded",
        "beamer-hyperlinks",
        "hyperlink-footnote-compat"
    )

    if (!$PublicFonts) {
        $tests += @("chinese-emphasis", "chinese-scale", "chinese-missing", "chinese-core", "tibetan-linebreaking", "ideographic-spacing")
    }
    foreach ($name in $tests) {
        $passes = if ($name -like "zh-contents-*" -or $name -in @("hyperlink-anchors", "index-native-preloaded", "index-native-multiple")) { 3 } elseif ($name -in @("feature-api-compat", "declared-bidi-audit", "longtable-links", "text-marks", "text-marks-beamer")) { 2 } else { 1 }
        foreach ($pass in 1..$passes) {
            Write-Host "Running $name (pass $pass of $passes)..."
            $texInput = "tests/$name.tex"
            if (!$PublicFonts -and $name -eq "cjk-punctuation") {
                $texInput = "\def\LocalCJK{}\input{$texInput}"
            }
            $texOutput = "tests/build-lua"
            & $lualatex.Source `
                -interaction=nonstopmode `
                -halt-on-error `
                "-output-directory=$texOutput" `
                $texInput | Out-Host
            if ($LASTEXITCODE -ne 0) {
                throw "LuaLaTeX regression failed: $name (pass $pass)"
            }
            if ($name -eq 'hyperlink-anchors' -and $pass -eq 1) {
                Push-Location $BuildRoot
                try {
                    & texindy -L english -C utf8 -M hyperlink-anchors-impe hyperlink-anchors.idx
                    if ($LASTEXITCODE -ne 0) { throw 'texindy occurrence regression failed.' }
                }
                finally { Pop-Location }
            }
            if ($pass -eq 1 -and $name -in @('index-native-preloaded', 'index-native-multiple')) {
                Push-Location $BuildRoot
                try {
                    if ($name -eq 'index-native-preloaded') {
                        & makeindex index-native-preloaded.idx
                        if ($LASTEXITCODE -ne 0) { throw 'Preloaded native makeindex regression failed.' }
                    }
                    else {
                        & texindy -L english -C utf8 -M index-native-multiple-impe index-native-multiple.idx
                        if ($LASTEXITCODE -ne 0) { throw 'Native default xindy regression failed.' }
                        & texindy -L english -C utf8 people.idx
                        if ($LASTEXITCODE -ne 0) { throw 'Native named xindy regression failed.' }
                    }
                }
                finally { Pop-Location }
            }
        }
    }
    & python (Join-Path $TestRoot 'test_bounded_command.py')
    if ($LASTEXITCODE -ne 0) { throw 'Build timeout/cancellation cleanup regression failed.' }
    & python (Join-Path $TestRoot 'check_ying.py') $BuildRoot
    if ($LASTEXITCODE -ne 0) { throw 'Ying theme regression failed.' }
    # Verify actual MLModern faces, including the former sans/mono recursion.
    # Keep the full LuaLaTeX-to-PDF pipeline inside a bounded subprocess.
    & python (Join-Path $RepoRoot 'scripts/run_bounded_command.py') --timeout 40 --log (Join-Path $BuildRoot 'mlmodern-styles-command.log') -- $lualatex.Source -interaction=nonstopmode -halt-on-error "-output-directory=$BuildRoot" 'tests/mlmodern-styles.tex'
    if ($LASTEXITCODE -ne 0) { throw 'MLModern end-to-end PDF build failed or timed out.' }
    & python (Join-Path $TestRoot 'check_mlmodern_styles.py') (Join-Path $BuildRoot 'mlmodern-styles.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'MLModern PDF used incorrect faces.' }

    & python (Join-Path $TestRoot 'check_math.py')
    if ($LASTEXITCODE) { throw 'Math or native theorem regression failed.' }

    # Exercise all starter documents, including their default PDF page sizes.
    # Article samples must resolve references via Biber, not merely compile
    # the first pass with unresolved citations.
    foreach ($template in @(
        "article_en", "article_zh", "book_en", "book_zh",
        "beamer_en", "beamer_zh"
    )) {
        $templateFile = "templates/$template/main.tex"
        $templateJob = "template-$template"
        Write-Host "Running starter-template smoke test: $template"
        & $lualatex.Source -interaction=nonstopmode -halt-on-error -no-shell-escape -recorder "-jobname=$templateJob" "-output-directory=$BuildRoot" $templateFile | Out-Host
        if ($LASTEXITCODE -ne 0) {
            throw "Starter template did not compile: $template"
        }
        if ($template -like 'article_*') {
            # Supply the local bibliography to Biber in the regression output
            # directory; copied starters can compile from their own folder.
            Copy-Item -LiteralPath (Join-Path $RepoRoot "templates/$template/references.bib") -Destination (Join-Path $BuildRoot "references.bib") -Force
            & biber "--input-directory=$BuildRoot" "--output-directory=$BuildRoot" $templateJob | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "Starter template Biber failed: $template" }
        }
        $extraPasses = if ($template -like 'beamer_*') { 1 } else { 2 }
        foreach ($pass in 1..$extraPasses) {
            & $lualatex.Source -interaction=nonstopmode -halt-on-error -no-shell-escape -recorder "-jobname=$templateJob" "-output-directory=$BuildRoot" $templateFile | Out-Host
            if ($LASTEXITCODE -ne 0) { throw "Starter template follow-up pass $pass failed: $template" }
        }
        & python (Join-Path $TestRoot 'check_starter_templates.py') $template (Join-Path $BuildRoot "$templateJob.pdf")
        if ($LASTEXITCODE -ne 0) { throw "Starter template PDF validation failed: $template" }
    }

    $layoutNegativeTests = @{
        'feature-negative-bib' = 'Unknown feature id'
        'feature-negative-header' = 'Unknown feature id'
        'font-negative-globalfonts' = 'nextsystem/setup/globalfonts'
        'font-negative-mainfonts' = 'nextsystem/setup/mainfonts'
        'font-negative-global' = 'Removed UseFont scope'
        'font-negative-mode' = 'Removed UseFont scope'
        'font-negative-preset' = 'Unknown font preset'
        'layout-negative-subtitle' = 'Unknown subtitle style'
        'layout-negative-subtitle-key' = 'nextsystem/setup/subtitle-style'
        'usewriting-negative-source' = 'Conflicting font resource selectors'
        'usewriting-negative-generic-vertical' = 'Vertical writing requires a profile'
        'usewriting-negative-local-multiple' = 'Local writing requires one binding'
        'usewriting-negative-global-vertical' = 'Offset requires cross-direction local'
        'usewriting-negative-duplicate-name' = 'already exists'
        'layout-negative-duplicate' = 'Duplicate document parameter'
        'layout-negative-duplicate-scope' = 'Duplicate local parameter'
        'layout-negative-local-page' = 'is not local'
        'layout-negative-direction' = 'reserved but not implemented'
        'layout-negative-incompatible' = 'nextsystem/setup/layout'
        'enumitem-list-width-negative' = 'No default \value for ''auditcustomi'''
    }
    foreach ($name in @($layoutNegativeTests.Keys | Sort-Object)) {
        & $lualatex.Source -interaction=nonstopmode -halt-on-error "-output-directory=$BuildRoot" "tests/$name.tex" | Out-Null
        $negativeLog = Get-Content -LiteralPath (Join-Path $BuildRoot "$name.log") -Raw
        if ($LASTEXITCODE -eq 0 -or $negativeLog -notmatch [regex]::Escape($layoutNegativeTests[$name])) {
            Write-Host (($negativeLog -split "`n" | Select-Object -Last 40) -join "`n")
            throw "Layout negative regression did not reject $name correctly (exit $LASTEXITCODE)."
        }
    }
    $enumitemWidthLog = Get-Content -LiteralPath (Join-Path $BuildRoot "enumitem-list-widths.log") -Raw
    if ($enumitemWidthLog -notmatch 'IMPE-TEST-ENUMITEM-LIST-WIDTHS-PASS' -or
        $enumitemWidthLog -match 'Negative labelwidth|Package impe Warning: Cannot (adapt|defer)') {
        throw "enumitem width regression failed or reported a list adaptation warning."
    }
    & python (Join-Path $TestRoot "check_sanskrit.py") $BuildRoot
    if ($LASTEXITCODE -ne 0) { throw "Sanskrit line breaking or PDF regression failed." }
    & python (Join-Path $TestRoot "check_bidi_box_mixed.py") (Join-Path $BuildRoot "bidi-box-mixed.pdf")
    if ($LASTEXITCODE -ne 0) { throw 'Bidi glyph order or mirroring failed.' }
    & python (Join-Path $TestRoot "check_bidi_paragraph.py") (Join-Path $BuildRoot "bidi-paragraph.pdf")
    if ($LASTEXITCODE -ne 0) { throw 'Paragraph direction or alignment failed.' }
    & python (Join-Path $TestRoot "check_bidi_table.py") $BuildRoot
    if ($LASTEXITCODE -ne 0) { throw 'Table text direction or column geometry failed.' }
    & python (Join-Path $TestRoot "check_declared_bidi_lists.py") (Join-Path $BuildRoot "declared-bidi-lists.pdf")
    if ($LASTEXITCODE -ne 0) { throw "Declared direction and list geometry PDF regression failed." }
    & python (Join-Path $TestRoot "check_declared_bidi_audit.py") (Join-Path $BuildRoot "declared-bidi-audit.pdf")
    if ($LASTEXITCODE -ne 0) { throw "Nested labels, serial numbers or counter references failed PDF regression." }
    & python (Join-Path $TestRoot 'check_text_marks.py') $BuildRoot
    if ($LASTEXITCODE -ne 0) { throw 'Text mark geometry or extraction failed.' }
    $punctuationMode = if ($PublicFonts) { "--public" } else { "--local" }
    & python (Join-Path $TestRoot "check_cjk_punctuation.py") $BuildRoot $punctuationMode
    if ($LASTEXITCODE -ne 0) { throw "CJK punctuation glyphs, spacing or line breaks failed." }
    $zhContentsPdfs = @("article", "book", "article-plain", "book-plain") | ForEach-Object { Join-Path $BuildRoot "zh-contents-$_.pdf" }
    & python (Join-Path $TestRoot "check_zh_contents.py") @zhContentsPdfs
    if ($LASTEXITCODE -ne 0) { throw "Chinese contents geometry, links or bookmarks failed PDF regression." }
    & python (Join-Path $TestRoot 'check_fallback_native.py') (Join-Path $BuildRoot 'fallback-native.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'Native CJK fallback PDF regression failed.' }
    & python (Join-Path $TestRoot 'check_fallback_native.py') (Join-Path $BuildRoot 'fallback-tangut-system.pdf') HaranoAjiMincho
    if ($LASTEXITCODE -ne 0) { throw 'Tangut punctuation system fallback PDF regression failed.' }
    & python (Join-Path $TestRoot 'check_fallback_native.py') (Join-Path $BuildRoot 'fallback-late-registration.pdf') IMPEFixture2
    if ($LASTEXITCODE -ne 0) { throw 'Late global font must enter existing CJK fallback chain.' }
    & python (Join-Path $TestRoot 'check_fallback_cjk_matrix.py') (Join-Path $BuildRoot 'fallback-cjk-glyph-matrix.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'CJK missing glyph did not honor SansBoldItalic matrix precedence.' }
    & python (Join-Path $TestRoot 'check_fallback_wenjin.py') (Join-Path $BuildRoot 'fallback-wenjin.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'WenJin fallback PDF check failed.' }
    & python (Join-Path $TestRoot 'check_vertical_wrapping.py') (Join-Path $BuildRoot 'vertical-wrapping.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'Inline vertical wrapping PDF check failed.' }
    $verticalArgs = @($BuildRoot)
    if ($PublicFonts) { $verticalArgs += '--public' }
    & python (Join-Path $TestRoot 'check_vertical_global.py') @verticalArgs
    if ($LASTEXITCODE -ne 0) { throw 'Global vertical routing PDF check failed.' }
    & python (Join-Path $TestRoot 'check_fallback_late.py') (Join-Path $BuildRoot 'fallback-late-registration.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'The glyph-level PDF span did not switch from fixture 1 to fixture 2 after late registration.' }
    & python (Join-Path $TestRoot 'check_fallback_native.py') (Join-Path $BuildRoot 'fallback-precedence.pdf') IMPEFixture2
    if ($LASTEXITCODE -ne 0) { throw 'Same-profile fallback precedence PDF regression failed.' }
    # Verify that actual glyph substitution emits an actionable warning,
    # and repeated occurrences of the same substitution are deduplicated.
    $isolation = Get-Content (Join-Path $BuildRoot 'chinese-isolation.log') -Raw
    if ($isolation -notmatch 'Missing character:.*U\+6F22' -or $isolation -match 'Glyph fallback for') {
        throw 'Chinese text silently crossed into a Japanese or Korean fallback.'
    }
    $nativeFallbackLog = Get-Content -LiteralPath (Join-Path $BuildRoot 'fallback-native.log') -Raw
    $nativeFallbackWarnings = [regex]::Matches($nativeFallbackLog, 'Glyph fallback for').Count
    if ($nativeFallbackWarnings -ne 4 -or
        $nativeFallbackLog -notmatch 'IMPEFixture3\.otf') {
        throw "Native CJK fallback warning regression: expected 4 distinct-source deduplicated CJK warnings, got $nativeFallbackWarnings."
    }
    $precedenceFallbackLog = Get-Content -LiteralPath (Join-Path $BuildRoot 'fallback-precedence.log') -Raw
    if ($precedenceFallbackLog -notmatch 'Glyph fallback for' -or
        $precedenceFallbackLog -notmatch 'IMPEFixture2\.otf') {
        throw 'CJK fallback must use the same-profile IMPEFixture2 ahead of cross-profile IMPEFixture1.'
    }
    $tangutFallbackLog = Get-Content -LiteralPath (Join-Path $BuildRoot 'fallback-tangut-system.log') -Raw
    if ([regex]::Matches($tangutFallbackLog, 'Glyph fallback for').Count -ne 1 -or
        ($tangutFallbackLog -replace '\r?\n', '') -notmatch 'HaranoAjiMincho-Regular\.otf') {
        throw 'Tangut system punctuation fallback must warn exactly once with its actual replacement font.'
    }
    & python (Join-Path $TestRoot 'check_native_index.py') (Join-Path $BuildRoot 'index-native-preloaded.pdf') (Join-Path $BuildRoot 'index-native-multiple.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'Native index interoperability PDF regression failed.' }
    & python (Join-Path $TestRoot 'check_longtable_links.py') (Join-Path $BuildRoot 'longtable-links.pdf')
    if ($LASTEXITCODE) { throw 'Longtable caption links have incorrect destinations.' }
    & python (Join-Path $TestRoot 'check_index_links.py') (Join-Path $BuildRoot 'hyperlink-anchors.pdf')
    if ($LASTEXITCODE -ne 0) {
        foreach ($suffix in @('idx', 'ind')) {
            $indexDebugPath = Join-Path $BuildRoot "hyperlink-anchors.$suffix"
            if (Test-Path -LiteralPath $indexDebugPath) {
                Write-Host "Index diagnostic: $indexDebugPath"
                Get-Content -LiteralPath $indexDebugPath | Out-Host
            }
        }
        throw 'PDF index link semantics failed.'
    }
    & python (Join-Path $TestRoot 'audit_pdf_links.py')  (Join-Path $BuildRoot 'hyperlink-anchors.pdf')  (Join-Path $BuildRoot 'feature-api-compat.pdf')  (Join-Path $BuildRoot 'beamer-hyperlinks.pdf')  (Join-Path $BuildRoot 'hyperlink-footnote-compat.pdf')
    if ($LASTEXITCODE -ne 0) { throw 'PDF internal link integrity audit failed.' }
    & $lualatex.Source -interaction=nonstopmode -halt-on-error "-output-directory=$BuildRoot" tests/font-unknown.tex | Out-Null
    if ($LASTEXITCODE -eq 0 -or
        (Get-Content (Join-Path $BuildRoot 'font-unknown.log') -Raw) -notmatch 'Unknown font family id') {
        throw 'Unknown generic family did not report the registry error.'
    }
    foreach ($name in @('font-sources-api', 'font-bundled-priority', 'drawing', 'hyperlink-anchors')) {
        $log = Get-Content (Join-Path $BuildRoot "$name.log") -Raw
        if (($log -replace '\s+', ' ') -match 'Falling back to LaTeX|Undefined control sequence|cannot be found|Option clash|duplicate ignored|destination with the same identifier') {
            throw "Unexpected runtime warning/error in $name."
        }
    }
    $bundledLog = (Get-Content (Join-Path $BuildRoot 'font-bundled-priority.log') -Raw) -replace '\s+', ''
    if ($bundledLog -notmatch 'IMPE-TEST-BUNDLED-FONT:.*font-source-bundle/lmroman10-regular' -or
        $bundledLog -notmatch 'IMPE-TEST-MIXED-FONT:.*\[lmroman10-bold.otf\]') {
        throw 'Bundled precedence / mixed system face regression failed.'
    }
    $LASTEXITCODE = 0 # The unknown-family case above intentionally fails.
}
finally {
    $env:TEXINPUTS = $oldTexInputs
}

foreach ($name in @("feature-api-compat", "citations-preloaded", "beamer-hyperlinks", "layout-config", "lang-option-zh", "layout-geometry-switch", "layout-publication-book-en", "layout-publication-book-zh", "layout-publication-article-en", "layout-publication-article-zh", "layout-publication-beamer", "layout-publication-beamer-43", "layout-publication-beamer-169", "layout-publication-beamer-zh", "layout-publication-native-geometry", "layout-publication-explicit-fontsize")) {
    $log = Get-Content -LiteralPath (Join-Path $BuildRoot "$name.log") -Raw
    $marker = "IMPE-TEST-$($name.ToUpperInvariant())-PASS"
    if ($log -notmatch [regex]::Escape($marker)) {
        throw "Feature 1.0.4 regression is missing marker: $marker"
    }
}
$preloadedLog = Get-Content -LiteralPath (Join-Path $BuildRoot "citations-preloaded.log") -Raw
if (($preloadedLog -replace '\s+', ' ') -notmatch 'biblatex was already loaded') {
    throw "Preloaded biblatex did not issue the compatibility warning."
}
$fontModeLog = Get-Content (Join-Path $BuildRoot "font-mode-aliases.log") -Raw
if ($fontModeLog -notmatch 'IMPE-TEST-FONT-MODE-ALIASES-PASS') {
    throw 'Font dispatch regression did not complete.'
}

$localLog = Get-Content (Join-Path $BuildRoot "local-font-override.log") -Raw
$compactLocalLog = $localLog -replace '\s',''
$expectedLocalFont = if ($PublicFonts) { 'IMPE-TEST-LOCAL-FONT:.*(?:lmroman|LMRoman|NotoSerifDevanagari)' } else { 'IMPE-TEST-LOCAL-FONT:.*NotoSerifDevanagari' }
if ($compactLocalLog -notmatch $expectedLocalFont) {
    throw "Local Hindi command did not retain its explicit font."
}
if ($compactLocalLog -notmatch ($expectedLocalFont.Replace('LOCAL-FONT', 'GENERIC-FONT'))) {
    throw 'Generic Hindi selection did not retain its explicit font.'
}
if ($localLog -notmatch 'IMPE-TEST-GLOBAL-ENTER-BEFORE' -or
    $localLog -notmatch 'IMPE-TEST-GLOBAL-ENTER-RESTORED' -or
    $localLog -match 'IMPE-TEST-GLOBAL-ENTER-(LOCAL|BOUNDARY)') {
    throw "Global routing did not suspend and restore around the local scope."
}

$hyperlinkLog = Get-Content (Join-Path $BuildRoot "hyperlink-anchors.log") -Raw
if ($hyperlinkLog -notmatch 'IMPE-TEST-HYPERLINK-ANCHORS-PASS') {
    throw "Hyperlink anchor regression is missing its pass marker."
}
if (($hyperlinkLog -replace '\s+', ' ') -match 'destination with the same identifier|duplicate ignored') {
    throw "Hyperlink anchor regression produced duplicate PDF destinations."
}

$mathLog = (Get-Content (Join-Path $BuildRoot "libertinus-math.log") -Raw) -replace '\s+', ''
foreach ($marker in @(
    "IMPE-TEST-MATH-FONT:libertinus",
    "IMPE-TEST-MATH-RESOLVED:LibertinusMath-Regular.otf",
    "IMPE-TEST-LIBERTINUS-MATH-PASS"
)) {
    if ($mathLog -notmatch [regex]::Escape($marker)) {
        throw "Libertinus math regression is missing marker: $marker"
    }
}

$packageEntryFiles = @(
    "impe.sty",
    "impeart.cls",
    "impebook.cls",
    "beamerthemeClean.sty",
    "impebeamer.cls",
    "beamerthemeYing.sty", "beamercolorthemeYing.sty", "beamerfontthemeYing.sty",
    "beamerinnerthemeYing.sty", "beamerouterthemeYing.sty"
)
foreach ($entryFile in $packageEntryFiles) {
    $entryName = [IO.Path]::GetFileNameWithoutExtension($entryFile)
    $entryText = Get-Content -LiteralPath (Join-Path $RepoRoot "package/$entryFile") -Raw -Encoding UTF8
    $metadataPattern = "\\Provides(?:Package|Class)\{$([regex]::Escape($entryName))\}\[$([regex]::Escape($ReleaseDateTeX)) v$([regex]::Escape($Version))\b"
    if ($entryText -notmatch $metadataPattern) {
        throw "$entryFile does not report $ReleaseDateTeX v$Version in its package/class metadata."
    }
}

$runtimeRoots = @("core", "catalog", "modules")
$genericRuntime = foreach ($root in $runtimeRoots) {
    Get-ChildItem (Join-Path $RepoRoot $root) -Recurse -File -Filter "*.tex" |
        Where-Object { $_.Name -notlike "impe-*" }
}
if ($genericRuntime) {
    $names = ($genericRuntime.FullName -join [Environment]::NewLine)
    throw "Non-namespaced runtime TeX files remain:$([Environment]::NewLine)$names"
}

# Canonical sources may not acquire legacy entry points. The compatibility
# regression fixture is the only current .tex document allowed to use next*.
$legacyTexWhitelist = @("tests/legacy-entry.tex")
$legacyEntryPattern = '\\(?:documentclass|usepackage)(?:\[[^\]]*\])?\{(?:next(?:system|art(?:_zh)?|book(?:_zh)?|report(?:_zh)?|beamer(?:_zh)?)|impe(?:art|book|report|beamer)_zh)\}'
$legacyTexUses = foreach ($file in Get-ChildItem -LiteralPath $RepoRoot -Recurse -File -Filter "*.tex") {
    $relativePath = $file.FullName.Substring($RepoRoot.Length).TrimStart([char[]](92, 47)).Replace([char]92, [char]47)
    if ($relativePath.StartsWith("tmp/", [StringComparison]::OrdinalIgnoreCase) -or
        $relativePath.StartsWith("tests/build-lua/", [StringComparison]::OrdinalIgnoreCase) -or
        $relativePath.StartsWith("papers/", [StringComparison]::OrdinalIgnoreCase) -or
        $relativePath.StartsWith("examples/", [StringComparison]::OrdinalIgnoreCase) -or
        $relativePath.StartsWith("tests/build/", [StringComparison]::OrdinalIgnoreCase) -or
        $relativePath.StartsWith("dist/", [StringComparison]::OrdinalIgnoreCase) -or
        $legacyTexWhitelist -contains $relativePath) {
        continue
    }
    if ((Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8) -match $legacyEntryPattern) {
        $relativePath
    }
}
if ($legacyTexUses) {
    throw "Legacy class or package entry points are used outside the compatibility whitelist:$([Environment]::NewLine)$($legacyTexUses -join [Environment]::NewLine)"
}

$manualPreviousTexInputs = $env:TEXINPUTS
if ($PublicFonts) {
    foreach ($family in $examples.Keys) {
        $face = $examples[$family]
        foreach ($target in (Get-ChildItem (Join-Path $publicFontRoot $family) -File)) {
            Copy-Item -LiteralPath $face -Destination $target.FullName -Force
        }
    }
    $env:TEXINPUTS = "$portablePublicInputRoot//$texInputSeparator"
}

# Probe actual text with the public CJK face, after replacing dummy fonts.
$env:TEXINPUTS = $testTexInputs
try {
    & python (Join-Path $TestRoot "check_verbatim.py") (Join-Path $BuildRoot "verbatim")
    if ($LASTEXITCODE) { throw "Verbatim layout regression failed" }
    & python (Join-Path $TestRoot "check_source_runs.py") (Join-Path $BuildRoot "verbatim")
    if ($LASTEXITCODE) { throw "Multilingual verbatim rendering failed" }
    $shapingInput = if ($PublicFonts) { 'tests/shaping.tex' } else { '\def\LocalProbe{}\input{tests/shaping.tex}' }
    & $lualatex.Source -no-shell-escape -recorder -interaction=nonstopmode -halt-on-error "-output-directory=$BuildRoot" "-jobname=shaping" $shapingInput | Out-Host
    if ($LASTEXITCODE) { throw "OpenType shaping regression failed" }
    foreach ($case in @("default-fonts", "default-override")) {
        & $lualatex.Source -no-shell-escape -recorder -interaction=nonstopmode -halt-on-error "-output-directory=$BuildRoot" "tests/$case.tex" | Out-Host
        if ($LASTEXITCODE) { throw "Default face probe failed for $case" }
    }
    if (!$PublicFonts) {
        & python (Join-Path $TestRoot "check_chinese_emphasis.py") $BuildRoot
        if ($LASTEXITCODE) { throw "Chinese emphasis geometry failed" }
    }
    $probeArgs = @($BuildRoot)
    if ($PublicFonts) { $probeArgs += "--public" }
    & python (Join-Path $TestRoot "check_defaults.py") @probeArgs
    if ($LASTEXITCODE) { throw "Default fonts or override loading failed" }
}
finally {
    if ($PublicFonts) { $env:TEXINPUTS = "$portablePublicInputRoot//$texInputSeparator" }
    else { $env:TEXINPUTS = $manualPreviousTexInputs }
}

$manuals = [ordered]@{}
Get-ChildItem -LiteralPath (Join-Path $RepoRoot "manual") -Directory |
    Sort-Object Name |
    ForEach-Object {
        $languageId = $_.Name
        $manualName = if ($languageId -eq "zh") { "impe-manual" } else { "impe-manual-$languageId" }
        $source = Join-Path $_.FullName "$manualName.tex"
        if (Test-Path -LiteralPath $source) {
            $manuals[$languageId] = [PSCustomObject]@{
                Language        = $languageId
                SourceDirectory = $_.FullName
                Source          = $source
                PdfName         = "$manualName.pdf"
                TrackedPdf      = Join-Path $_.FullName "$manualName.pdf"
            }
        }
    }
if ($manuals.Count -eq 0) {
    throw "No manuals were discovered for regression testing."
}
$manualLanguages = @($manuals.Keys)

foreach ($languageId in $manualLanguages) {
    $manualDirectory = "manual/$languageId"
    foreach ($forbiddenName in @("VERSION", "impe-showcase.pdf", "main.pdf")) {
        if (Test-Path -LiteralPath (Join-Path $RepoRoot "$manualDirectory/$forbiddenName")) {
            throw "$manualDirectory must not contain copied repository resource $forbiddenName."
        }
    }
}
if (Get-ChildItem -LiteralPath (Join-Path $RepoRoot "manual/showcase") -File |
    Where-Object { $_.Name -like "*-SAVE-ERROR" }) {
    throw "The canonical showcase directory contains SAVE-ERROR leftovers."
}
if (Test-Path -LiteralPath (Join-Path $RepoRoot "archive")) {
    throw "A repository-local archive directory must not be introduced."
}

if (-not $SkipManualBuilds) {
if ($PublicFonts) {
    # The published manual examples show their preambles in verbatim blocks.
    # Activate their shortcuts only for these builds, after the runtime probes.
    Add-Content -LiteralPath (Join-Path $publicInputRoot "impe.local.tex") -Encoding UTF8 -Value (
        '\AddToHook{begindocument/before}{\UseFont{hindi,chinese_simplified,chinese_traditional,japanese,korean}}'
    )
}
$singleManualBuildRoots = [ordered]@{}
$manualInvocations = @()
foreach ($languageId in $manualLanguages) {
    $singleBuildRoot = Join-Path $BuildRoot "manual-$languageId"
    $singleManualBuildRoots[$languageId] = $singleBuildRoot
    $manualInvocations += @{ Language = $languageId; Output = $singleBuildRoot }
}
$manualBuildAllA = Join-Path $BuildRoot "manual-all-a"
$manualBuildAllB = Join-Path $BuildRoot "manual-all-b"
$manualInvocations += @(
    @{ Language = "all"; Output = $manualBuildAllA },
    @{ Language = "all"; Output = $manualBuildAllB }
)
foreach ($manualInvocation in $manualInvocations) {
    & (Join-Path $RepoRoot "scripts/build_manual.ps1") `
        -Language $manualInvocation.Language `
        -OutputRoot $manualInvocation.Output `
        -NoUpdateTracked
    if ($LASTEXITCODE -ne 0) {
        throw "Scripted $($manualInvocation.Language) manual build failed."
    }
}

foreach ($languageId in $manualLanguages) {
    $expectedPdfName = $manuals[$languageId].PdfName
    $actualPdfNames = @(
        Get-ChildItem -LiteralPath $singleManualBuildRoots[$languageId] -Filter "impe-manual*.pdf" -File |
            ForEach-Object { $_.Name }
    )
    if ($actualPdfNames.Count -ne 1 -or $actualPdfNames[0] -ne $expectedPdfName) {
        throw "The $languageId-only manual build produced an incorrect artifact set: $($actualPdfNames -join ', ')"
    }
}

foreach ($languageId in $manualLanguages) {
    $manualPdfName = $manuals[$languageId].PdfName
    $manualHashA = (Get-FileHash -LiteralPath (Join-Path $manualBuildAllA $manualPdfName) -Algorithm SHA256).Hash
    $manualHashB = (Get-FileHash -LiteralPath (Join-Path $manualBuildAllB $manualPdfName) -Algorithm SHA256).Hash
    if ($manualHashA -ne $manualHashB) {
        throw "Independent builds of $manualPdfName must be byte-for-byte reproducible."
    }
    $trackedManual = $manuals[$languageId].TrackedPdf
    if (-not (Test-Path -LiteralPath $trackedManual)) {
        throw "Tracked manual PDF is missing: $trackedManual"
    }
    if (-not $PublicFonts) {
        $trackedHash = (Get-FileHash -LiteralPath $trackedManual -Algorithm SHA256).Hash
        if ($trackedHash -ne $manualHashA) {
            throw "Tracked $manualPdfName does not match the reproducible scripted build."
        }
    }
}

$latexmk = Get-Command latexmk -ErrorAction Stop
$directManualSpecs = @(
    foreach ($languageId in $manualLanguages) {
        $manual = $manuals[$languageId]
        if (-not (Test-Path -LiteralPath (Join-Path $manual.SourceDirectory ".latexmkrc"))) {
            continue
        }
        $manualSourceText = Get-Content -LiteralPath $manual.Source -Raw -Encoding UTF8
        if ($manualSourceText -notmatch '\\documentclass(?:\[[^\]]*\])?\{(?<class>[^}]+)\}') {
            throw "Could not discover the document class for direct manual build: $($manual.Source)"
        }
        [PSCustomObject]@{
            Id     = $languageId
            Root   = $manual.SourceDirectory
            Source = [IO.Path]::GetFileName($manual.Source)
            Class  = "$($Matches['class']).cls"
        }
    }
)
foreach ($manualSpec in $directManualSpecs) {
    $sourceBaseName = [IO.Path]::GetFileNameWithoutExtension($manualSpec.Source)
    $jobName = "$sourceBaseName-direct"
    $directBuildRoot = Join-Path $BuildRoot "manual-direct/$($manualSpec.Id)"
    New-Item -ItemType Directory -Path $directBuildRoot -Force | Out-Null
    $directOutputDirectory = $directBuildRoot.Replace([char]92, [char]47)
    $directPdf = Join-Path $directBuildRoot "$jobName.pdf"
    $directLog = Join-Path $directBuildRoot "$jobName.log"
    $directFls = Join-Path $directBuildRoot "$jobName.fls"
    $directOutput = @()
    Push-Location $manualSpec.Root
    try {
        $previousErrorActionPreference = $ErrorActionPreference
        try {
            $ErrorActionPreference = "Continue"
            $directArgs = @(
                "-g", "-lualatex", "-interaction=nonstopmode", "-halt-on-error", "-recorder",
                "-outdir=$directOutputDirectory", "-auxdir=$directOutputDirectory",
                "-jobname=$jobName", $manualSpec.Source
            )
            $directOutput = & $latexmk.Source @directArgs 2>&1
            $directExitCode = $LASTEXITCODE
        }
        finally {
            $ErrorActionPreference = $previousErrorActionPreference
        }
        $directOutput | Out-File -LiteralPath (Join-Path $directBuildRoot "latexmk-output.log") -Encoding utf8
        if ($directExitCode -ne 0) {
            throw "Direct latexmk build failed for $($manualSpec.Id) (exit $directExitCode)."
        }

        $missingDirectFiles = @(
            @($directPdf, $directLog, $directFls) | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) }
        )
        if ($missingDirectFiles.Count -gt 0) {
            throw "Direct $($manualSpec.Id) manual build is missing: $($missingDirectFiles -join ', ')."
        }
        $directLogText = Get-Content -LiteralPath $directLog -Raw
        $normalizedDirectFls = (Get-Content -LiteralPath $directFls -Raw).Replace([char]92, [char]47).ToLowerInvariant()
        $expectedRepoClass = (Join-Path $RepoRoot "package/$($manualSpec.Class)").Replace([char]92, [char]47).ToLowerInvariant()
        $expectedVersion = "../../version"
        $expectedShowcase = "../showcase/impe-showcase.pdf"
        foreach ($expectedInput in @($expectedRepoClass, $expectedVersion, $expectedShowcase)) {
            if (-not $normalizedDirectFls.Contains($expectedInput)) {
                throw "Direct $($manualSpec.Id) build did not resolve repository input $expectedInput."
            }
        }
        if ($directLogText -notmatch '(?s)Output written on .*?\([3-9][0-9] pages') {
            throw "Direct $($manualSpec.Id) build did not include both manual appendices."
        }
    }
    catch {
        Write-Host "Direct $($manualSpec.Id) manual build source directory: $($manualSpec.Root)"
        Write-Host "Direct $($manualSpec.Id) manual build output directory: $directBuildRoot"
        $directOutput | Out-Host
        Get-ChildItem -LiteralPath $directBuildRoot -Force | Select-Object Name, Length | Out-Host
        throw
    }
    finally {
        Pop-Location
    }
}

} # end manual builds

foreach ($languageId in $manualLanguages) {
    $manualSourceText = Get-Content -LiteralPath $manuals[$languageId].Source -Raw -Encoding UTF8
    foreach ($requiredText in @(
        "\appendix",
        "\label{app:showcase}",
        "\includepdf[pages=3-6,landscape=true]"
    )) {
        if (-not $manualSourceText.Contains($requiredText)) {
            throw "$languageId manual source is missing required appendix marker: $requiredText"
        }
    }
    # The included Showcase retains its own page number; the host manual must
    # suppress its running page style before inclusion.
    if ($manualSourceText -notmatch '(?s)\\clearpage\s+\\pagestyle\{empty\}\s+\\IfFileExists\{\\IMPEShowcaseFile\}') {
        throw "$languageId manual source must disable the host page style before embedding the Showcase."
    }
    if ($manualSourceText.Contains('pagecommand={}')) {
        throw "$languageId manual source must not restore the host page style on embedded Showcase pages."
    }
    if ($manualSourceText -notmatch '(?s)\\appendix\s+\\section\{[^}]+\}.*\\section\{[^}]+\}\\label\{app:showcase\}') {
        throw "$languageId manual source must contain Appendix A before Appendix B Showcase."
    }
    foreach ($relativeResource in @("../../VERSION", "../showcase/impe-showcase.pdf")) {
        if (-not $manualSourceText.Contains($relativeResource)) {
            throw "$languageId manual source does not use canonical repository resource $relativeResource."
        }
    }
}

if ($RunFormalReleaseChecks) {
    $releaseRoot = Join-Path $BuildRoot "release"
    & (Join-Path $RepoRoot "scripts/build_release.ps1") `
        -OutputRoot $releaseRoot `
        -SkipFull
    if ($LASTEXITCODE -ne 0) {
        throw "Release construction regression failed."
    }

    $coreZip = Join-Path $releaseRoot "IMPE-LaTeX-System-v$Version-core.zip"
    if (-not (Test-Path -LiteralPath $coreZip)) {
        throw "Expected GitHub core archive was not created."
    }
    $expectedReleaseAssets = @(
        foreach ($languageId in $manualLanguages) {
            [IO.Path]::GetFileNameWithoutExtension($manuals[$languageId].PdfName) + "-$Version.pdf"
        }
        "impe-showcase-$Version.pdf"
    )
    foreach ($releaseAsset in $expectedReleaseAssets) {
        if (-not (Test-Path -LiteralPath (Join-Path $releaseRoot $releaseAsset))) {
            throw "Expected versioned release asset was not created: $releaseAsset"
        }
    }

    # Verify that independent GitHub Core builds are reproducible.
    $reproReleaseRoot = Join-Path $BuildRoot "release-reproducibility"
    & (Join-Path $RepoRoot "scripts/build_release.ps1") `
        -OutputRoot $reproReleaseRoot `
        -SkipFull `
        -SkipManualReproducibility
    if ($LASTEXITCODE -ne 0) {
        throw "Reproducible GitHub Core construction regression failed."
    }
    $reproCoreZip = Join-Path $reproReleaseRoot "IMPE-LaTeX-System-v$Version-core.zip"
    if (-not (Test-Path -LiteralPath $reproCoreZip)) {
        throw "Independent GitHub Core archive is missing."
    }
    $coreHash = (Get-FileHash -LiteralPath $coreZip -Algorithm SHA256).Hash
    $reproCoreHash = (Get-FileHash -LiteralPath $reproCoreZip -Algorithm SHA256).Hash
    if ($coreHash -ne $reproCoreHash) {
        throw "Independent GitHub Core builds must be byte-for-byte reproducible."
    }

    $env:TEXINPUTS = $manualPreviousTexInputs

    $coreInspect = Join-Path $BuildRoot "core-inspect"
    Expand-Archive -LiteralPath $coreZip -DestinationPath $coreInspect -Force
    if (Get-ChildItem -LiteralPath $coreInspect -Recurse -Filter impereport.cls) {
        throw "Retired report class in Core archive."
    }
    foreach ($file in @("beamerthemeClean.sty",
                        "core/lua/impe-font-access.lua","core/lua/impe-router.lua","core/lua/impe-render.lua","core/lua/impe-assets.lua","core/lua/impe-svg.lua")) {
        if (-not (Test-Path (Join-Path $coreInspect $file))) { throw "Core archive missing $file" }
    }
    if (Test-Path -LiteralPath (Join-Path $coreInspect "examples")) {
        throw "Core release must not contain examples/."
    }
    $installTexmf = Join-Path $BuildRoot "install-texmf"
    & (Join-Path $coreInspect "install.ps1") -TexmfRoot $installTexmf -NoRefresh -SkipVSCodePrompt
    if ($LASTEXITCODE -ne 0) {
        throw "Core installer regression failed."
    }
    $canonicalInstall = Join-Path $installTexmf "tex/latex/impe"
    if (Test-Path (Join-Path $canonicalInstall "impereport.cls")) {
        throw "Retired report class installed."
    }
    foreach ($required in @(
        "impe-system.tex", "impe-class-options.tex",
        "core/system/impe-system-core.tex",
        "catalog/impe-fonts-catalog.tex", "modules/features/impe-feature-math.tex",
        "core/lua/impe-router.lua"
    ) + $packageEntryFiles) {
        if (-not (Test-Path (Join-Path $canonicalInstall $required))) {
            throw "Canonical install is missing $required."
        }
    }
    $oldInstalledTexInputs = $env:TEXINPUTS
    $portableCanonicalInstall = $canonicalInstall.Replace([char]92, [char]47)
    $env:TEXINPUTS = "$portableCanonicalInstall//$texInputSeparator"
    try {
        foreach ($name in @("canonical-entry", "ying-navigation")) {
            $installOutput = Join-Path $BuildRoot "installed-$name"
            New-Item -ItemType Directory -Force -Path $installOutput | Out-Null
            & $lualatex.Source `
                -interaction=nonstopmode `
                -halt-on-error `
                "-output-directory=$installOutput" `
                "tests/$name.tex" | Out-Host
            if ($LASTEXITCODE -ne 0) {
                throw "Installed entry-point regression failed: $name"
            }
        }
    }
    finally {
        $env:TEXINPUTS = $oldInstalledTexInputs
    }
}

$env:TEXINPUTS = $manualPreviousTexInputs

if (-not $PublicFonts) {
    # These probes inspect actual regional and script-specific faces.
    foreach ($probe in 'check_route_order.py', 'check_controls.py') {
        & python (Join-Path $TestRoot $probe)
        if ($LASTEXITCODE) { throw "Full-library regression failed: $probe" }
    }
}

Write-Host "All IMPE regression checks passed."
