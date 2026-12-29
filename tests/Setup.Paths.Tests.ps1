param(
    [string]$SetupScript = (Join-Path $PSScriptRoot '../installer-integration/Setup.ps1'),
    [string]$MapTool,
    [string]$OutputDirectory = (Join-Path ([IO.Path]::GetTempPath()) ('fhcm-setup-paths-' + [guid]::NewGuid().ToString('N')))
)
$ErrorActionPreference = 'Stop'
$SetupScript = (Resolve-Path -LiteralPath $SetupScript).Path
$repository = Split-Path -Parent (Split-Path -Parent $SetupScript)
New-Item -ItemType Directory -Path $OutputDirectory -ErrorAction Stop | Out-Null

$cases = @(
    @{ name = 'existing-paths'; ini = "[launcher]`r`ngame_folder={GAME}`r`n[title-1a96545b]`r`nfolder={GAME}`r`ncontent={CONTENT}`r`n" },
    @{ name = 'title-only'; ini = "[title-1a96545b]`r`nfolder=Anthem`r`ncontent=`r`n" },
    @{ name = 'missing-title-path'; ini = "[launcher]`r`ngame_folder={GAME}`r`n[title-1a96545b]`r`ncontent=`r`n" },
    @{ name = 'spaced-relative-paths'; ini = "[launcher]`r`ngame_folder = Anthem`r`n[title-1a96545b]`r`nfolder = Anthem`r`ncontent = StormIsland`r`n" },
    @{ name = 'indented-uppercase-utf16'; ini = "[LAUNCHER]`r`n  GAME_FOLDER = Anthem`r`n[TITLE-1A96545B]`r`n  FOLDER = Anthem`r`n  CONTENT = StormIsland`r`n"; utf16 = $true },
    @{ name = 'missing-sections'; ini = "[graphics]`r`nrender_height=1080`r`n" },
    @{ name = 'missing-content-key'; ini = "[launcher]`r`ngame_folder={GAME}`r`n[title-1a96545b]`r`nfolder={GAME}`r`n"; noContent = $true },
    @{ name = 'unrelated-title'; ini = "[launcher]`r`ngame_folder={GAME}`r`n[title-1a96545b]`r`nfolder={GAME}`r`ncontent={CONTENT}`r`n[title-12345678]`r`nfolder=OtherGame`r`ncontent=OtherDLC`r`n" }
)
$results = foreach ($case in $cases) {
    $root = Join-Path $OutputDirectory $case.name
    $assets = Join-Path $root 'setup-assets'
    $game = Join-Path $root 'owned/Game'
    $runtime = Join-Path $root 'owned/Azimuth'
    $content = Join-Path $root 'owned/StormIsland'
    $destination = Join-Path $root 'FHCM Library/FHCM Library'
    foreach ($folder in @($assets, "$game/Mount/mediaoverride/stripped", "$runtime/data/titles/1A96545B/saves/player-1", $content)) {
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
    }
    [IO.File]::WriteAllText("$game/Mount/forza_durango_release_final.exe", 'fixture only')
    [IO.File]::WriteAllText("$game/Mount/mediaoverride/stripped/gamedbRC.slt", 'fixture only')
    [IO.File]::WriteAllText("$runtime/azimuth.exe", 'fixture only')
    $text = $case.ini.Replace('{GAME}', $game).Replace('{CONTENT}', $content)
    $encoding = if ($case.utf16) { [Text.Encoding]::Unicode } else { [Text.UTF8Encoding]::new($false) }
    [IO.File]::WriteAllText("$runtime/data/azimuth.ini", $text, $encoding)
    $owned = Join-Path $root 'owned'
    $originalFiles = @(Get-ChildItem -LiteralPath $owned -Recurse -File | ForEach-Object {
        [pscustomobject]@{ path = $_.FullName; bytes = $_.Length; hash = (Get-FileHash -LiteralPath $_.FullName).Hash }
    })
    foreach ($file in @('Manager.Core.ps1', 'Manager.Maps.ps1', 'Manager.Library.ps1')) {
        Copy-Item -LiteralPath (Join-Path $repository "installer-integration/manager/$file") -Destination $assets
    }
    foreach ($file in @('DevLabVisibility.dll', 'DevLabKeyboard.dll', 'd3dcompiler_47.dll')) {
        [IO.File]::WriteAllText((Join-Path $assets $file), 'fixture only')
    }
    $request = Join-Path $assets 'request.json'
    @{ destination = $destination; game = $game; runtime = $runtime; content = $(if ($case.noContent) { '' } else { $content }) } |
        ConvertTo-Json | Set-Content -LiteralPath $request -Encoding UTF8
    if ($MapTool) {
        $arguments = @('setup', $destination, $game, $runtime)
        if (!$case.noContent) { $arguments += $content }
        $output = & $MapTool @arguments 2>&1
    } else {
        $output = & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $SetupScript -Request $request 2>&1
    }
    $exitCode = $LASTEXITCODE
    $log = @($output | ForEach-Object { $_.ToString() }) -join "`n"
    [IO.File]::WriteAllText((Join-Path $root 'setup-output.txt'), $log)
    $failure = ''
    try {
        if ($exitCode) { throw "Setup exited $exitCode" }
        . (Join-Path $destination 'manager/Manager.Core.ps1')
        $ini = Read-Fh2Ini (Join-Path $destination 'runtime/data/azimuth.ini')
        $expectedGame = Join-Path $destination 'game'
        $expectedContent = if ($case.noContent) { '' } else { Join-Path $destination 'content/StormIsland' }
        if ($ini['launcher/game_folder'] -ne $expectedGame -or $ini['title-1a96545b/folder'] -ne $expectedGame -or $ini['title-1a96545b/content'] -ne $expectedContent) {
            throw 'Prepared paths do not match profiles.json'
        }
        if ($case.name -eq 'unrelated-title' -and ($ini['title-12345678/folder'] -ne 'OtherGame' -or $ini['title-12345678/content'] -ne 'OtherDLC')) {
            throw 'Unrelated title configuration changed'
        }
        $copied = [IO.File]::ReadAllText((Join-Path $destination 'runtime/data/azimuth.ini'))
        if ([regex]::Matches($copied, '(?im)^\s*\[title-1a96545b\]\s*$').Count -ne 1) {
            throw 'Duplicate FH2 title section'
        }
        $afterFiles = @(Get-ChildItem -LiteralPath $owned -Recurse -File | ForEach-Object {
            [pscustomobject]@{ path = $_.FullName; bytes = $_.Length; hash = (Get-FileHash -LiteralPath $_.FullName).Hash }
        })
        if (Compare-Object $originalFiles $afterFiles -Property path,bytes,hash) {
            throw 'Owned source files changed'
        }
        Test-Fh2Profile 'dev' | Out-Null
        Assert-Fh2ActiveMap
    } catch { $failure = $_.Exception.Message }
    [pscustomobject]@{ case = $case.name; passed = !$failure; setupExit = $exitCode; failure = $failure; pathMismatch = $log -match 'Profile game path mismatch: launcher/game_folder' }
}
$results | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'results.json') -Encoding UTF8
$results | Format-Table -AutoSize
if (@($results | Where-Object { !$_.passed }).Count) { exit 1 }
