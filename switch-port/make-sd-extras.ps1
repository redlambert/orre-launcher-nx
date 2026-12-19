# make-sd-extras.ps1: updates the local copy of this repo on a Windows PC from GitHub, makes the Switch SD card's extras
# with it (later generations with the 3DS models, story and team data, heroes' models, walks, language packs) and leaves
# them as one zip in Downloads to copy onto the SD card. Run it straight from GitHub:
#   irm https://raw.githubusercontent.com/redlambert/orre-launcher-nx/main/switch-port/make-sd-extras.ps1 | iex
# It finds by itself: the local copy (a folder with switch-port\sd-extras.js and src\main.js; $env:ORRE_REPO to choose
# it), the PC launcher's data folder (installed or portable), your Colosseum disc (and XD's) from the PC launcher's
# settings or the SD card, and the 3DS models the PC launcher made. Set $env:ORRE_COLOSSEUM_ISO (and $env:ORRE_XD_ISO)
# first to choose the discs yourself. The SD card files are made in a temporary folder that's removed after.

$ErrorActionPreference = 'Stop'
# (Windows PowerShell's download progress display slows downloads to a crawl: off for them, on for the zip's own bar)
$ProgressPreference = 'SilentlyContinue'
$repo = 'redlambert/orre-launcher-nx'
$work = Join-Path $env:TEMP 'orre-sd-extras'
$stamp = (Get-Date).ToString('MMMdd_HHmm').ToLower()
$zipOut = Join-Path ([Environment]::GetFolderPath('UserProfile')) "Downloads\orre-sd-extras_$stamp.zip"
$steps = 7
function Step($n, $text) { Write-Host ""; Write-Host "[$n/$steps] $text" -ForegroundColor Cyan }
function Fail($text) { Write-Host ""; Write-Host "Stopped: $text" -ForegroundColor Red; throw $text }

# ---- 1. Node.js (the script is the PC launcher's own JavaScript)
Step 1 'Node.js'
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host '  not installed: installing Node.js LTS with winget'
    winget install -e --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) { Fail 'Node.js did not install; close PowerShell, open it again and run the same command' }
}
Write-Host "  node $(node --version)"

# ---- 2. the local copy, updated with the newest code from GitHub (every file of main written over it; files that
# aren't in main, like switch-port\work, are kept)
Step 2 "your local copy, updated from github.com/$repo"
function IsRepo($dir) { (Test-Path (Join-Path $dir 'switch-port\sd-extras.js')) -and (Test-Path (Join-Path $dir 'src\main.js')) }
$src = $env:ORRE_REPO
if (-not $src) {
    $roots = @(@{ path = [Environment]::GetFolderPath('UserProfile'); depth = 5 }, @{ path = 'C:\'; depth = 3 })
    $roots += Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -ne 'C:\' -and (Test-Path (Join-Path $_.Root '.')) -and -not (Test-Path (Join-Path $_.Root 'switch\orre-launcher')) } | ForEach-Object { @{ path = $_.Root; depth = 4 } }
    $found = foreach ($r in $roots) {
        Write-Host "  looking in $($r.path)"
        Get-ChildItem $r.path -Recurse -Depth $r.depth -Filter 'sd-extras.js' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Directory.Name -eq 'switch-port' -and $_.FullName -notlike "$env:TEMP*" -and (IsRepo $_.Directory.Parent.FullName) }
    }
    $src = $found | Sort-Object LastWriteTime -Descending | Select-Object -ExpandProperty Directory -First 1 | ForEach-Object { $_.Parent.FullName }
    if (($found | Measure-Object).Count -gt 1) { Write-Host "  more than one copy found, using the newest: $(($found | ForEach-Object { $_.Directory.Parent.FullName }) -join ', ')" -ForegroundColor Yellow }
}
if (-not $src -or -not (IsRepo $src)) { Fail "no local copy found; set it with: `$env:ORRE_REPO = 'full path to the folder'  then run the same command again" }
Write-Host "  $src"
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Path $work | Out-Null
$repoZip = Join-Path $work 'repo.zip'
Invoke-WebRequest "https://github.com/$repo/archive/refs/heads/main.zip" -OutFile $repoZip -UseBasicParsing
Expand-Archive $repoZip -DestinationPath $work -Force
$fresh = Join-Path $work 'orre-launcher-nx-main'
if (-not (Test-Path (Join-Path $fresh 'switch-port\sd-extras.js'))) { Fail "the download has no switch-port\sd-extras.js" }
robocopy $fresh $src /E /NFL /NDL /NJH /NP /R:1 /W:1 | Out-Null
if ($LASTEXITCODE -ge 8) { Fail "the local copy couldn't be updated (robocopy exit $LASTEXITCODE)" }
$LASTEXITCODE = 0
Remove-Item $fresh -Recurse -Force
Write-Host "  updated from main"

# the pinned game's limits (host/colo.h: the most a later generations file may hold; host/packcries.c: whether Mega
# Evolutions keep their own cries), as ./setup.sh fetch would put them in work/
$pins = Get-Content (Join-Path $src 'switch-port\pins.env')
$gameRepo = (($pins | Where-Object { $_ -match '^PORT_REPO=' }) -replace '^PORT_REPO=', '') -replace '\.git$', ''
$gameCommit = ($pins | Where-Object { $_ -match '^PORT_COMMIT=' }) -replace '^PORT_COMMIT=', ''
$hostDir = Join-Path $src 'switch-port\work\pokemon-colosseum\host'
New-Item -ItemType Directory -Path $hostDir -Force | Out-Null
foreach ($file in 'colo.h', 'packcries.c') {
    try { Invoke-WebRequest "$gameRepo/raw/commit/$gameCommit/host/$file" -OutFile (Join-Path $hostDir $file) -UseBasicParsing; Write-Host "  the game's $file (commit $($gameCommit.Substring(0, 7)))" }
    catch { Write-Host "  the game's $file couldn't be downloaded ($($_.Exception.Message)): made without it" -ForegroundColor Yellow }
}

# ---- 3. the PC launcher's data folder: the installed launcher's, else a portable one under D:\orre-launcher
Step 3 "the PC launcher's data folder"
$dataCandidates = @((Join-Path $env:APPDATA 'colosseum-launcher'), (Join-Path $env:APPDATA 'Colosseum Launcher'))
if (Test-Path 'D:\orre-launcher') {
    $dataCandidates += Get-ChildItem 'D:\orre-launcher' -Directory -Recurse -Depth 3 -Filter 'Colosseum-Launcher-Portable' -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }
}
$data = $dataCandidates | Where-Object { Test-Path (Join-Path $_ 'preferences.json') } | Select-Object -First 1
if (-not $data) { Fail "no PC launcher data folder (preferences.json) in: $($dataCandidates -join ', ')" }
Write-Host "  $data"

# ---- 4. the discs: from the PC launcher's settings (every .iso or .gcm path in preferences.json), checked by their ID
Step 4 'your Colosseum and XD discs'
function DiscId($file) {
    try { $fs = [IO.File]::OpenRead($file); $b = New-Object byte[] 8; [void]$fs.Read($b, 0, 8); $fs.Close()
          return @{ id = [Text.Encoding]::ASCII.GetString($b, 0, 6); revision = $b[7] } } catch { return $null }
}
$prefs = Get-Content (Join-Path $data 'preferences.json') -Raw
$paths = [regex]::Matches($prefs, '"((?:[^"\\]|\\.)+\.(?:iso|gcm))"', 'IgnoreCase') | ForEach-Object { $_.Groups[1].Value -replace '\\\\', '\' } | Select-Object -Unique
$colosseum = $env:ORRE_COLOSSEUM_ISO; $xd = $env:ORRE_XD_ISO
foreach ($p in $paths) {
    if (-not (Test-Path -LiteralPath $p)) { continue }
    $d = DiscId $p
    if (-not $colosseum -and $d -and $d.id -eq 'GC6E01' -and $d.revision -eq 0) { $colosseum = $p }
    if (-not $xd -and $d -and $d.id -eq 'GXXE01') { $xd = $p }
}
# (else the disc on the SD card, where the Switch launcher reads it)
if (-not $colosseum -or -not $xd) {
    foreach ($drive in Get-PSDrive -PSProvider FileSystem) {
        foreach ($game in 'colosseum', 'pokemon-xd') {
            $dir = Join-Path $drive.Root "switch\orre-launcher\$game"
            if (-not (Test-Path $dir)) { continue }
            foreach ($f in Get-ChildItem $dir -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.iso', '.gcm' }) {
                $d = DiscId $f.FullName
                if (-not $colosseum -and $d -and $d.id -eq 'GC6E01' -and $d.revision -eq 0) { $colosseum = $f.FullName }
                if (-not $xd -and $d -and $d.id -eq 'GXXE01') { $xd = $f.FullName }
            }
        }
    }
}
if (-not $colosseum) { Fail "no North American Colosseum disc (GC6E01) in the PC launcher's settings or on the SD card; set it with: `$env:ORRE_COLOSSEUM_ISO = 'full path to the .iso'  then run the same command again" }
Write-Host "  Colosseum: $colosseum"
if ($xd) { Write-Host "  XD: $xd" } else { Write-Host '  XD: none in the PC launcher settings, made for Colosseum only' }

# ---- 5. the 3DS models the PC launcher made (Settings, Later generations, Pokemon models, 3DS Pokemon ROM)
Step 5 'the 3DS models'
$models = Join-Path $data 'usum-models\models'
if (Test-Path (Join-Path $models 'mega-evolution.bin')) { Write-Host "  $models" }
else { $models = $null; Write-Host "  none in $data\usum-models\models: later generation Pokemon are made as Substitute dolls" -ForegroundColor Yellow }

# ---- 6. sd-extras.js (its own progress bar for the later generations)
Step 6 'making the SD card files'
$out = Join-Path $work 'out'
$sdArgs = @("$src\switch-port\sd-extras.js", '--colosseum', $colosseum, '--sd', "$out\switch",
            '--story', (Join-Path $data 'story-edits.json'), '--online', (Join-Path $data 'preferences.json'))
if ($xd) { $sdArgs += @('--xd', $xd) }
if ($models) { $sdArgs += @('--models', $models) }
$walks = Join-Path $data 'usum-models\walks.bin'
if (Test-Path $walks) { $sdArgs += @('--walks', $walks) }
Push-Location $src
try { & node @sdArgs; if ($LASTEXITCODE -ne 0) { Fail "sd-extras.js stopped (exit $LASTEXITCODE): see the lines above" } }
finally { Pop-Location }

# ---- 7. one zip in Downloads holding switch\..., with a progress bar and time left
Step 7 "zipping into $zipOut"
$ProgressPreference = 'Continue'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$root = $out
$files = Get-ChildItem (Join-Path $root 'switch') -Recurse -File
$total = ($files | Measure-Object Length -Sum).Sum; if (-not $total) { $total = 1 }
if (Test-Path $zipOut) { Remove-Item $zipOut -Force }
$zip = [IO.Compression.ZipFile]::Open($zipOut, 'Create')
$done = 0; $start = Get-Date
try {
    foreach ($f in $files) {
        $entry = $f.FullName.Substring($root.Length + 1) -replace '\\', '/'
        $elapsed = ((Get-Date) - $start).TotalSeconds
        $left = if ($done -gt 0) { [int]($elapsed * ($total - $done) / $done) } else { -1 }
        Write-Progress -Activity 'Zipping the SD card files' -Status "$([math]::Round($done / 1MB)) of $([math]::Round($total / 1MB)) MB: $entry" -PercentComplete ([math]::Min(100, 100 * $done / $total)) -SecondsRemaining $left
        $level = if ($f.Extension -eq '.bin' -and $f.Length -gt 50MB) { 'Fastest' } else { 'Optimal' }
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $entry, $level)
        $done += $f.Length
    }
} finally { $zip.Dispose(); Write-Progress -Activity 'Zipping the SD card files' -Completed }
$span = (Get-Date) - $start
Write-Host "  $($files.Count) files, took $([math]::Floor($span.TotalMinutes)) min $($span.Seconds) s"
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "Done: $zipOut" -ForegroundColor Green
Write-Host 'It holds a switch folder: it goes onto the root of the SD card, merging with the switch folder there.'
