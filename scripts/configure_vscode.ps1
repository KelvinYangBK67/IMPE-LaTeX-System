# Windows PowerShell 5.1 and PowerShell Core. Edit only the requested JSONC
# spans. In particular, never serialize the user's settings or existing arrays.
param(
    [Alias('-settings')][string]$Settings,
    [Alias('-latexmk')][string]$Latexmk = 'latexmk'
)
$ErrorActionPreference = 'Stop'
$Utf8 = [Text.UTF8Encoding]::new($false, $true)
$ToolKey = 'latex-workshop.latex.tools'
$RecipeKey = 'latex-workshop.latex.recipes'
$DefaultKey = 'latex-workshop.latex.recipe.default'
$ToolName = 'impe-lualatexmk'
$RecipeName = 'IMPE LuaLaTeX'

# Anchored lexical rules. Comments are trivia only between complete tokens.
$Trivia = [regex]'\G(?:[ \t\r\n]+|//[^\r\n]*|/\*(?:[^*]|\*(?!/))*\*/)*'
$Token = [regex]'\G(?:"(?:[^"\\\x00-\x1f]|\\(?:["\\/bfnrt]|u[0-9a-fA-F]{4}))*"|true|false|null|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?|[][{}:,])'

function Read-Token($Reader) {
    $pos = $Reader.End + $Trivia.Match($Reader.Text, $Reader.End).Length
    $Reader.Start = $pos
    $Reader.End = $pos
    $Reader.Token = ''
    if ($pos -eq $Reader.Text.Length) { return }
    $m = $Token.Match($Reader.Text, $pos)
    if (!$m.Success) { throw "Invalid JSONC token or comment at offset $pos." }
    $Reader.Token = $m.Value
    $Reader.End += $m.Length
}

function Read-StringToken($Reader) {
    if (!$Reader.Token.StartsWith('"')) { throw "Expected a string at offset $($Reader.Start)." }
    # The lexer has already restricted escapes to the JSON grammar.
    $text = [regex]::Unescape($Reader.Token.Substring(1, $Reader.Token.Length - 2))
    [void]$Utf8.GetByteCount($text)
    Read-Token $Reader
    return $text
}

function Read-Value($Reader, [int]$Depth = 0) {
    if ($Depth -gt 128) { throw 'JSONC nesting limit exceeded.' }
    $node = @{ Start = $Reader.Start; End = $Reader.End; Kind = $Reader.Token[0] }
    if ($node.Kind -eq '"') {
        $node.Text = Read-StringToken $Reader
    } elseif ($node.Kind -in '{', '[') {
        $object = $node.Kind -eq '{'
        $closing = if ($object) { '}' } else { ']' }
        $node.Fields = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
        $node.Items = [Collections.Generic.List[object]]::new()
        Read-Token $Reader
        while ($Reader.Token -ne $closing) {
            if ($object) {
                $key = Read-StringToken $Reader
                if ($node.Fields.ContainsKey($key)) { throw "Duplicate JSONC key at offset $($Reader.Start)." }
                if ($Reader.Token -ne ':') { throw "Expected ':' at offset $($Reader.Start)." }
                Read-Token $Reader
            }
            $child = Read-Value $Reader ($Depth + 1)
            if ($object) { $node.Fields.Add($key, $child) }
            $node.Items.Add($child)
            if ($Reader.Token -eq $closing) { break }
            if ($Reader.Token -ne ',') { throw "Expected ',' at offset $($Reader.Start)." }
            Read-Token $Reader
        }
        $node.End = $Reader.End
        Read-Token $Reader
    } else {
        if ($Reader.Token -in '', ':', ',', '}', ']') { throw "Expected a value at offset $($Reader.Start)." }
        Read-Token $Reader
    }
    return $node
}

function Read-Settings([string]$Source) {
    $reader = @{ Text = $Source; End = 0 }
    Read-Token $reader
    $result = Read-Value $reader
    if ($result.Kind -ne '{' -or $reader.Token) { throw 'Expected one JSONC settings object.' }
    return $result
}

function Merge-Settings([string]$Source) {
    $nl = if ($Source.Contains("`r`n")) { "`r`n" } else { "`n" }
    if (!$Source.Trim()) {
        $tail = if (!$Source -or $Source.EndsWith("`n")) { $nl } else { '' }
        $Source = '{}' + $tail
    }
    $root = Read-Settings $Source
    $edits = [Collections.Generic.List[object]]::new()
    $missing = [Collections.Generic.List[string]]::new()
    $tool = [ordered]@{
        name = $ToolName
        cwd = '%DIR%'
        command = $Latexmk.Replace('\','/')
        args = @('-lualatex','-synctex=1','-interaction=nonstopmode','-file-line-error',
                 '-halt-on-error','-outdir=%OUTDIR%','%DOCFILE_EXT%')
    }
    $recipe = [ordered]@{ name = $RecipeName; tools = @($ToolName) }
    foreach ($key in $ToolKey, $RecipeKey, $DefaultKey) {
        $field = $root.Fields[$key]
        if ($key -eq $DefaultKey) {
            $value = ConvertTo-Json -Compress $RecipeName
            if ($field) {
                if ($field.Kind -ne '"') { throw "$key must be a string." }
                if (!$RecipeName.Equals($field.Text)) {
                    $edits.Add(@{ Start=$field.Start; End=$field.End; Text=$value })
                }
                continue
            }
        } else {
            $entry = if ($key -eq $ToolKey) { $tool } else { $recipe }
            $json = ConvertTo-Json -Compress -InputObject $entry
            $value = "[$json]"
            if ($field) {
                if ($field.Kind -ne '[') { throw "$key must be an array." }
                $found = $false
                foreach ($item in $field.Items) {
                    if ($item.Kind -ne '{' -or $item.Fields['name'].Kind -ne '"') {
                        throw "Expected named objects in $key."
                    }
                    if (!$entry.name.Equals($item.Fields['name'].Text)) { continue }
                    # Do not silently adopt a user's same-name custom command.
                    $conflict = "Conflicting or duplicate entry '$($entry.name)' in $key."
                    if ($found -or $item.Fields.Count -ne $entry.Count) { throw $conflict }
                    $found = $true
                    foreach ($property in $entry.Keys) {
                        $existing = $item.Fields[$property]
                        $wanted = $entry[$property]
                        if ($wanted -is [array]) {
                            if ($existing.Kind -ne '[' -or $existing.Items.Count -ne $wanted.Count) { throw $conflict }
                            for ($i=0; $i -lt $wanted.Count; $i++) {
                                if (!$wanted[$i].Equals($existing.Items[$i].Text)) { throw $conflict }
                            }
                        } elseif ($existing.Kind -ne '"') { throw $conflict }
                        elseif (!$wanted.Equals($existing.Text)) {
                            if ($property -ne 'command' -or
                                $existing.Text -notmatch '(^|[\\/])latexmk(?:\.exe)?$') { throw $conflict }
                            $edits.Add(@{ Start=$existing.Start; End=$existing.End; Text=(ConvertTo-Json -Compress $wanted) })
                        }
                    }
                }
                if (!$found) {
                    $at = $field.Start + 1
                    $separator = if ($field.Items.Count) { ',' } else { '' }
                    $edits.Add(@{ Start=$at; End=$at; Text="$nl    $json$separator" })
                }
                continue
            }
        }
        $missing.Add('  "' + $key + '": ' + $value)
    }
    if ($missing.Count) {
        $at = $root.Start + 1
        $separator = if ($root.Items.Count) { ',' } else { '' }
        $edits.Add(@{ Start=$at; End=$at; Text=($nl + ($missing -join ",$nl") + $separator + $nl) })
    }
    foreach ($edit in ($edits | Sort-Object { $_.Start } -Descending)) {
        $Source = $Source.Remove($edit.Start, $edit.End - $edit.Start).Insert($edit.Start, $edit.Text)
    }
    [void](Read-Settings $Source)
    return $Source
}

function Update-Settings([string]$Path) {
    $id = [Guid]::NewGuid().ToString('N')
    $temp = "$Path.impe-$id.tmp"
    $created = $false
    $handle = $null
    try {
        # Deny concurrent writers on Windows, allowing the atomic rename.
        $exists = [IO.File]::Exists($Path)
        if ($exists) {
            $attrs = [IO.File]::GetAttributes($Path)
            if ($attrs -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing a linked settings file.' }
            $handle = [IO.File]::Open($Path, 'Open', 'Read', ([IO.FileShare]::Read -bor [IO.FileShare]::Delete))
            $original = [IO.File]::ReadAllBytes($Path)
            $source = $Utf8.GetString($original)
        } else {
            $source = ''
        }
        $bom = $source.Length -gt 0 -and $source[0] -eq [char]0xfeff
        $result = Merge-Settings $source.Substring([int]$bom)
        if ($bom) { $result = [char]0xfeff + $result }
        if ($result.Equals($source)) { return 'already current' }
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
        $stream = [IO.File]::Open($temp, 'CreateNew', 'Write', 'None')
        $created = $true
        try {
            $bytes = $Utf8.GetBytes($result)
            $stream.Write($bytes, 0, $bytes.Length)
            $stream.Flush($true)
        } finally { $stream.Dispose() }
        if ($exists) {
            if ($attrs -band [IO.FileAttributes]::ReadOnly) { throw 'Settings are read-only.' }
            $stamp = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss')
            $backup = "$Path.impe-$stamp-$id.bak"
            [IO.File]::Copy($Path, $backup, $false)
            Write-Host "Backup: $backup"
            foreach ($file in $backup, $Path) {
                if (!$source.Equals($Utf8.GetString([IO.File]::ReadAllBytes($file)))) {
                    throw 'Settings changed during editing. Please retry.'
                }
            }
            [IO.File]::Replace($temp, $Path, [NullString]::Value)
        } else {
            [IO.File]::Move($temp, $Path)
        }
        $created = $false
        return 'configured'
    } finally {
        if ($handle) { $handle.Dispose() }
        if ($created) { [IO.File]::Delete($temp) }
    }
}

try {
    if (!$Settings) {
        if (!$env:APPDATA) { throw 'APPDATA is unavailable; pass --settings.' }
        $Settings = Join-Path $env:APPDATA 'Code/User/settings.json'
    }
    $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Settings)
    $status = Update-Settings $path
    Write-Host "IMPE LaTeX Workshop integration: $status ($path)"
    exit 0
} catch {
    [Console]::Error.WriteLine("VS Code settings were not changed: $($_.Exception.Message)")
    exit 2
}
