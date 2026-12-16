param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [Parameter(Mandatory)][string]$StageRoot,
    [Parameter(Mandatory)][string[]]$Paths
)
$ErrorActionPreference = 'Stop'
# Copy only reviewed files. Do not copy an unfiltered local font tree.
$records = @{}
foreach ($line in (Get-Content -LiteralPath (Join-Path $RepoRoot 'font_licenses/FONT-NOTICES.md') -Encoding UTF8)) {
    if ($line -cmatch '^\| \x60(assets/fonts/[^\x60]+)\x60 \| \x60([a-f0-9]{64})\x60 \|$') {
        if ($records.ContainsKey($Matches[1])) { throw "Duplicate notice for $($Matches[1])" }
        $records[$Matches[1]] = $Matches[2]
    }
}
foreach ($license in @('WenJinMincho-LICENSE.md','LXGWWenKaiTC-OFL.txt','OFL-1.1.txt','IPA-Font-License-v1.0.md','NomNaTong-MIT-LICENSE.md','SyrCOM-Meltho-LICENSE.txt','NotoSansEgyptianHieroglyphs-OFL.txt')) {
    if (!(Test-Path -LiteralPath (Join-Path $RepoRoot "font_licenses/$license") -PathType Leaf)) {
        throw "Missing license file $license"
    }
}
foreach ($relative in $Paths) {
    if (!$records.ContainsKey($relative) -or $relative.Contains('..') -or $relative.Contains('\')) {
        throw "No exact license record for $relative"
    }
    $source = Join-Path $RepoRoot $relative
    if (!(Test-Path -LiteralPath $source -PathType Leaf) -and $relative.StartsWith('assets/fonts/libertinus/')) {
        $source = & kpsewhich ([IO.Path]::GetFileName($relative))
        if (!$source) { throw "Missing $relative. Install TeX Live libertinus-fonts." }
    }
    $target = Join-Path $StageRoot $relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    Copy-Item -LiteralPath $source -Destination $target
    if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $records[$relative]) {
        throw "Unreviewed font bytes at $relative. Review and update FONT-NOTICES.md before packaging."
    }
}
Write-Host "Verified and staged $($Paths.Count) approved fonts."
