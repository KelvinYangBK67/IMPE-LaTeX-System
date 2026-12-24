param(
    [string]$TexmfRoot = (Join-Path $HOME "texmf"),
    [switch]$NoRefresh,
    [switch]$ConfigureVSCode,
    [switch]$SkipVSCodePrompt
)

$ErrorActionPreference = "Stop"

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$IsReleaseRoot = Test-Path -LiteralPath (Join-Path $ScriptRoot "impe.sty")
$RepoRoot = if ($IsReleaseRoot) { $ScriptRoot } else { Split-Path -Parent $ScriptRoot }
$PackageSourceRoot = if ($IsReleaseRoot) { $ScriptRoot } else { Join-Path $RepoRoot "package" }
$TexmfRoot = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($TexmfRoot)
$PackageRoot = Join-Path $TexmfRoot "tex/latex/impe"
$RuntimeFiles = @(
    "impe-system.tex",
    "impe-class-options.tex",
    "impe.sty",
    "impeart.cls",
    "impebook.cls",
    "beamerthemeClean.sty",
    "impebeamer.cls",
    "beamerthemeYing.sty",
    "beamercolorthemeYing.sty",
    "beamerfontthemeYing.sty",
    "beamerinnerthemeYing.sty",
    "beamerouterthemeYing.sty",
    "impe.local.example.tex"
)

$RuntimeDirs = @(
    "core",
    "catalog",
    "modules",
    "assets",
    "font_licenses"
)

$InstallWarnings = New-Object System.Collections.Generic.List[string]

function Add-InstallWarning {
    param([string]$Message)
    $InstallWarnings.Add($Message) | Out-Null
    Write-Warning $Message
}

function Copy-ManagedFile {
    param(
        [string]$Source,
        [string]$Target
    )

    try {
        $parent = Split-Path -Parent $Target
        if ($parent) {
            [IO.Directory]::CreateDirectory($parent) | Out-Null
        }
        if (Test-Path -LiteralPath $Target -PathType Container) {
            throw "Expected a file, found a directory: $Target"
        }
        Copy-Item -LiteralPath $Source -Destination $Target -Force -ErrorAction Stop
    }
    catch {
        throw "Failed to copy $Source -> $Target : $($_.Exception.Message)"
    }
}

function Remove-StaleItem {
    param([string]$Path)

    try {
        if (Test-Path -LiteralPath $Path) {
            Remove-Item -Recurse -Force -LiteralPath $Path
        }
    }
    catch {
        Add-InstallWarning "Failed to remove stale item $Path : $($_.Exception.Message)"
    }
}

function Sync-ManagedDirectory {
    param(
        [string]$SourceRoot,
        [string]$TargetRoot
    )

    # Enumerated FullName can expand RUNNER~1 even when TargetRoot is
    # still short. Match child names at each level, never slice path strings.
    if ((Test-Path -LiteralPath $TargetRoot) -and
        ((Get-Item -LiteralPath $TargetRoot -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Refusing to synchronize through a directory link: $TargetRoot"
    }
    [IO.Directory]::CreateDirectory($TargetRoot) | Out-Null
    $expected = @{}
    foreach ($item in (Get-ChildItem -LiteralPath $SourceRoot -Force)) {
        $target = Join-Path $TargetRoot $item.Name
        $expected[$item.Name] = $true
        if ($item.PSIsContainer) {
            Sync-ManagedDirectory -SourceRoot $item.FullName -TargetRoot $target
        }
        else {
            Copy-ManagedFile -Source $item.FullName -Target $target
        }
    }
    foreach ($item in (Get-ChildItem -LiteralPath $TargetRoot)) {
        if (-not $expected.ContainsKey($item.Name)) {
            Remove-StaleItem -Path $item.FullName
        }
    }
}

$HasBundledAssets = Test-Path -LiteralPath (Join-Path $RepoRoot "assets/fonts")
$InstallFlavor = if ($HasBundledAssets) { "full" } else { "core" }

Write-Host "Installing IMPE LaTeX System to user texmf..."
Write-Host "  Source:      $RepoRoot"
Write-Host "  Destination: $PackageRoot"
Write-Host "  Package:     $InstallFlavor"

if ($HasBundledAssets) {
    Write-Host "  Bundled font library: present"
    Write-Host "  Note: public Full releases contain only fonts approved for redistribution."
    Write-Host "  Local installs may include other fonts obtained by the user; public-release filtering does not apply to local installation."
}
else {
    Write-Host "  Bundled font library: not present"
    Write-Host "  Note: this is a core install; fonts must be provided separately"
}

foreach ($required in @("core/lua/impe-router.lua", "catalog/impe-fonts-catalog.tex", "modules")) {
    if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot $required))) {
        throw "Missing runtime source: $required"
    }
}
[IO.Directory]::CreateDirectory($PackageRoot) | Out-Null

foreach ($file in $RuntimeFiles) {
    $source = Join-Path $PackageSourceRoot $file
    $target = Join-Path $PackageRoot $file
    Copy-ManagedFile -Source $source -Target $target
}

# Directory sync does not cover retired top-level entry files.
$retiredClass = Join-Path $PackageRoot "impereport.cls"
if (Test-Path -LiteralPath $retiredClass -PathType Leaf) {
    Remove-Item -LiteralPath $retiredClass -Force
}

foreach ($dir in $RuntimeDirs) {
    $source = Join-Path $RepoRoot $dir
    $target = Join-Path $PackageRoot $dir
    if (-not (Test-Path -LiteralPath $source)) {
        continue
    }
    Sync-ManagedDirectory -SourceRoot $source -TargetRoot $target
}

$InstalledLocalOverride = Join-Path $PackageRoot "impe.local.tex"
if ($HasBundledAssets) {
    $InstalledFontRoot = (Join-Path $PackageRoot "assets/fonts") -replace '\\','/'
    $writeAutoOverride = $true
    if (Test-Path -LiteralPath $InstalledLocalOverride) {
        $existingOverride = Get-Content -LiteralPath $InstalledLocalOverride -Raw
        if ($existingOverride -notmatch "Auto-generated during installation") {
            $writeAutoOverride = $false
            Write-Host "  Preserving user-managed impe.local.tex."
        }
    }
    if ($writeAutoOverride) {
        @(
            "% Auto-generated during installation."
            "% This file anchors the bundled font root inside the installed texmf tree."
            "\SetCatalogFontRoot{$InstalledFontRoot}"
        ) | Set-Content -Encoding UTF8 -LiteralPath $InstalledLocalOverride
    }
}
elseif (Test-Path -LiteralPath $InstalledLocalOverride) {
    $localOverrideText = Get-Content -LiteralPath $InstalledLocalOverride -Raw
    if ($localOverrideText -match "Auto-generated during installation") {
        Remove-Item -Force -LiteralPath $InstalledLocalOverride
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $PackageRoot "core/lua/impe-router.lua") -PathType Leaf)) {
    throw "Router missing after installation in $PackageRoot"
}

if (-not $NoRefresh) {
    $mktexlsr = Get-Command mktexlsr -ErrorAction SilentlyContinue
    if ($mktexlsr) {
        Write-Host "Refreshing TeX filename database with mktexlsr..."
        & $mktexlsr.Source $TexmfRoot
    }
    else {
        Write-Warning "mktexlsr not found in PATH. Refresh the TeX filename database manually if needed."
    }
}

Write-Host ""
$VSCodeUserDirectory = if ($env:APPDATA) { Join-Path $env:APPDATA "Code/User" } else { "" }
$VSCodeHelper = Join-Path $ScriptRoot "configure_vscode.ps1"
$EnableVSCode = [bool]$ConfigureVSCode
if (-not $EnableVSCode -and -not $SkipVSCodePrompt -and
    -not $env:CI -and [Environment]::UserInteractive -and
    $VSCodeUserDirectory -and (Test-Path -LiteralPath $VSCodeUserDirectory)) {
    Write-Host ""
    Write-Host "LaTeX Workshop can use latexmk -lualatex."
    $reply = Read-Host "Configure VS Code and make IMPE LuaLaTeX the default recipe? [y/N]"
    $EnableVSCode = ($reply -match '^(y|yes)$')
}
if ($EnableVSCode) {
    try {
        & $VSCodeHelper
        if ($LASTEXITCODE -ne 0) { Add-InstallWarning "VS Code configuration failed. See the settings error above." }
    }
    catch {
        Add-InstallWarning "VS Code configuration failed: $($_.Exception.Message)"
    }
}
Write-Host "Installation complete."
Write-Host "You can now use:"
Write-Host "  \documentclass{impebeamer}"
Write-Host "  \UseTemplateSet{...}"
if ($HasBundledAssets) {
    Write-Host "Bundled font assets were installed with this package."
}
else {
    Write-Host "No bundled font assets were installed; point your local setup to a font library if needed."
}

if ($InstallWarnings.Count -gt 0) {
    Write-Host ""
    Write-Host "Completed with warnings:"
    foreach ($warning in $InstallWarnings) {
        Write-Host "  - $warning"
    }
}
