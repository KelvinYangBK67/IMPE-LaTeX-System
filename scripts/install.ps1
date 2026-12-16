param(
    [string]$TexmfRoot = (Join-Path $HOME "texmf"),
    [switch]$NoRefresh,
    [switch]$ConfigureVSCode,
    [switch]$SkipVSCodePrompt
)

$ErrorActionPreference = "Stop"

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$IsReleaseRoot = Test-Path (Join-Path $ScriptRoot "impe.sty")
$RepoRoot = if ($IsReleaseRoot) { $ScriptRoot } else { Split-Path -Parent $ScriptRoot }
$PackageSourceRoot = if ($IsReleaseRoot) { $ScriptRoot } else { Join-Path $RepoRoot "package" }
$PackageRoot = Join-Path $TexmfRoot "tex/latex/impe"
$RuntimeFiles = @(
    "impe-system.tex",
    "impe-class-options.tex",
    "impe.sty",
    "impeart.cls",
    "impebook.cls",
    "impereport.cls",
    "impebeamer.cls",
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
            New-Item -ItemType Directory -Force -Path $parent | Out-Null
        }
        Copy-Item -Force $Source $Target
    }
    catch {
        Add-InstallWarning "Failed to copy $Source -> $Target : $($_.Exception.Message)"
    }
}

function Remove-StaleItem {
    param([string]$Path)

    try {
        if (Test-Path $Path) {
            Remove-Item -Recurse -Force $Path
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

    if (-not (Test-Path $SourceRoot)) {
        return
    }

    New-Item -ItemType Directory -Force -Path $TargetRoot | Out-Null

    $sourceFiles = Get-ChildItem -Path $SourceRoot -Recurse -File
    $sourceFileMap = @{}

    foreach ($file in $sourceFiles) {
        $relative = $file.FullName.Substring($SourceRoot.Length).TrimStart('\','/')
        $sourceFileMap[$relative] = $true
        $targetFile = Join-Path $TargetRoot $relative
        Copy-ManagedFile -Source $file.FullName -Target $targetFile
    }

    $sourceDirs = Get-ChildItem -Path $SourceRoot -Recurse -Directory
    $sourceDirSet = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($dir in $sourceDirs) {
        $relative = $dir.FullName.Substring($SourceRoot.Length).TrimStart('\','/')
        if ($relative) {
            $sourceDirSet.Add($relative) | Out-Null
            New-Item -ItemType Directory -Force -Path (Join-Path $TargetRoot $relative) | Out-Null
        }
    }

    foreach ($file in (Get-ChildItem -Path $TargetRoot -Recurse -File -ErrorAction SilentlyContinue)) {
        $relative = $file.FullName.Substring($TargetRoot.Length).TrimStart('\','/')
        if (-not $sourceFileMap.ContainsKey($relative)) {
            Remove-StaleItem -Path $file.FullName
        }
    }

    $targetDirs = Get-ChildItem -Path $TargetRoot -Recurse -Directory -ErrorAction SilentlyContinue |
        Sort-Object { $_.FullName.Length } -Descending
    foreach ($dir in $targetDirs) {
        $relative = $dir.FullName.Substring($TargetRoot.Length).TrimStart('\','/')
        if ($relative -and -not $sourceDirSet.Contains($relative)) {
            Remove-StaleItem -Path $dir.FullName
        }
    }
}

$HasBundledAssets = Test-Path (Join-Path $RepoRoot "assets/fonts")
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

New-Item -ItemType Directory -Force -Path $PackageRoot | Out-Null

foreach ($file in $RuntimeFiles) {
    $source = Join-Path $PackageSourceRoot $file
    $target = Join-Path $PackageRoot $file
    Copy-ManagedFile -Source $source -Target $target
}

foreach ($dir in $RuntimeDirs) {
    $source = Join-Path $RepoRoot $dir
    $target = Join-Path $PackageRoot $dir
    if (-not (Test-Path $source)) {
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
        ) | Set-Content -Encoding UTF8 $InstalledLocalOverride
    }
}
elseif (Test-Path $InstalledLocalOverride) {
    $localOverrideText = Get-Content -LiteralPath $InstalledLocalOverride -Raw
    if ($localOverrideText -match "Auto-generated during installation") {
        Remove-Item -Force $InstalledLocalOverride
    }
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
$VSCodeHelper = Join-Path $ScriptRoot "configure_vscode.py"
$EnableVSCode = [bool]$ConfigureVSCode
if (-not $EnableVSCode -and -not $SkipVSCodePrompt -and
    -not $env:CI -and [Environment]::UserInteractive -and
    $VSCodeUserDirectory -and (Test-Path -LiteralPath $VSCodeUserDirectory)) {
    Write-Host ""
    Write-Host "LaTeX Workshop can use latexmk -lualatex."
    $reply = Read-Host "Configure VS Code user settings for IMPE? [y/N]"
    $EnableVSCode = ($reply -match '^(y|yes)$')
}
if ($EnableVSCode) {
    $PythonCommand = Get-Command python -ErrorAction SilentlyContinue
    if (-not $PythonCommand) {
        Add-InstallWarning "The optional VS Code settings editor requires Python."
    } else {
        & $PythonCommand.Source $VSCodeHelper
        if ($LASTEXITCODE -ne 0) { Add-InstallWarning "VS Code configuration failed." }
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
