# Installs or updates Spoken and its English voice packs from Spoken's pack server, file by file.
# Usage: & spoken.ps1 <AddOns folder>   (install.ps1 runs it)
#
# Spoken's own installer, Spoken Manager, reads the same channel: index-v2.json names each pack's
# current rev, packs/<id>/<rev>.json lists its files by sha256, and blobs/<sha256> serves each file.
# A rerun downloads only files that changed; an interrupted run resumes from the blobs it kept.
param([Parameter(Mandatory)] [string] $AddOns)

$ErrorActionPreference = 'Stop'
$Base = 'https://packs.spoken.quest/'
$UserAgent = 'Hearthkit-installer'
$Packs = @(
    'SpokenQuestsAudioAlliance',
    'SpokenQuestsAudioHorde',
    'SpokenQuestsAudioShared',
    'SpokenQuestsAudioGossip',
    'SpokenPlacesAudio',
    'SpokenReadablesAudio',
    'SpokenBossesAudio'
)
Add-Type -AssemblyName System.IO.Compression.FileSystem

# curl.exe ships with Windows 10 1803 and later; --parallel needs curl 7.66 or later.
$ParallelCurl = $null
$curl = Get-Command curl.exe -ErrorAction SilentlyContinue
if ($curl -and ((& $curl.Source --version | Select-Object -First 1) -match '^curl (\d+\.\d+)') -and [version]$Matches[1] -ge [version]'7.66') {
    $ParallelCurl = $curl.Source
}

function Get-Bytes($Url) {
    for ($attempt = 1; ; $attempt++) {
        try {
            $client = New-Object Net.WebClient
            $client.Headers['User-Agent'] = $UserAgent
            return $client.DownloadData($Url)
        } catch {
            if ($attempt -ge 4) { throw }
            Start-Sleep -Seconds (2 * $attempt)
        } finally {
            if ($client) { $client.Dispose() }
        }
    }
}

# The signed JSON text of an envelope ({"signed": "...", "sig": "..."}).
function Get-Signed($Url) {
    ([Text.Encoding]::UTF8.GetString((Get-Bytes $Url)) | ConvertFrom-Json).signed
}

function Get-Sha256Text($Text) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))) -replace '-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Test-Blob($Path, $Sha, $Size) {
    $item = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
    if (-not $item -or $item.PSIsContainer -or $item.Length -ne $Size) { return $false }
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -eq $Sha
}

# Downloads blobs (sha -> size) into the cache, checks each against its hash, and reuses ones kept
# from an earlier run; a recent curl.exe fetches them in parallel, otherwise one by one.
function Get-Blobs($Cache, $Blobs, $Label) {
    $missing = @($Blobs.Keys | Where-Object { -not (Test-Blob (Join-Path $Cache $_) $_ $Blobs[$_]) })
    if ($missing.Count -eq 0) { return }
    $mb = [math]::Round((($missing | ForEach-Object { $Blobs[$_] }) | Measure-Object -Sum).Sum / 1MB)
    Write-Host "  ${Label}: downloading $($missing.Count) files, $mb MB"
    if ($ParallelCurl) {
        $config = Join-Path $Cache 'curl.txt'
        $lines = foreach ($sha in $missing) {
            "url = `"$($Base)blobs/$sha`""
            "output = `"$((Join-Path $Cache "$sha.part") -replace '\\', '/')`""
        }
        [IO.File]::WriteAllLines($config, $lines)
        & $ParallelCurl --parallel --parallel-max 12 --fail --show-error --retry 3 --user-agent $UserAgent --config $config
    } else {
        $done = 0
        foreach ($sha in $missing) {
            [IO.File]::WriteAllBytes((Join-Path $Cache "$sha.part"), (Get-Bytes "$($Base)blobs/$sha"))
            $done++
            Write-Progress -Activity $Label -Status "$done / $($missing.Count) files" -PercentComplete (100 * $done / $missing.Count)
        }
        Write-Progress -Activity $Label -Completed
    }
    $failed = 0
    foreach ($sha in $missing) {
        $part = Join-Path $Cache "$sha.part"
        if (Test-Blob $part $sha $Blobs[$sha]) {
            Move-Item -LiteralPath $part -Destination (Join-Path $Cache $sha) -Force
        } else {
            Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
            $failed++
        }
    }
    if ($failed) { throw "$Label`: $failed files failed to download. Run the installer again to resume." }
}

function Get-TocVersion($Folder) {
    $toc = Join-Path $Folder ((Split-Path $Folder -Leaf) + '.toc')
    if (-not (Test-Path -LiteralPath $toc)) { return $null }
    $match = Select-String -LiteralPath $toc -Pattern '^## Version:\s*(.+?)\s*$' | Select-Object -First 1
    if ($match) { $match.Matches[0].Groups[1].Value }
}

function Install-SpokenAddon($Cache, $Index) {
    $newest = @($Index.addons.spoken | Where-Object { $_.version -notmatch '-' } |
        Sort-Object { [version]$_.version } -Descending)[0]
    if ((Get-TocVersion (Join-Path $AddOns 'Spoken')) -eq $newest.version) {
        Write-Host "Spoken $($newest.version) already installed"
        return
    }
    Get-Blobs $Cache @{ $newest.sha256 = [long]$newest.size } 'Spoken'
    $unpacked = Join-Path $Cache 'spoken-addon'
    if (Test-Path -LiteralPath $unpacked) { Remove-Item -LiteralPath $unpacked -Recurse -Force }
    [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $Cache $newest.sha256), $unpacked)
    foreach ($folder in Get-ChildItem -LiteralPath $unpacked -Directory) {
        $target = Join-Path $AddOns $folder.Name
        $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        if ($existing -and $existing.LinkType) { Write-Host "  skipped $($folder.Name): it is a link"; continue }
        if ($existing) { Remove-Item -LiteralPath $target -Recurse -Force }
        Move-Item -LiteralPath $folder.FullName -Destination $target
    }
    Write-Host "installed Spoken $($newest.version)"
}

function Install-Pack($Cache, $PackId, $Entry) {
    $text = Get-Signed "$($Base)packs/$PackId/$($Entry.rev).json"
    if ((Get-Sha256Text $text) -ne $Entry.manifestSha256) { throw "${PackId}: manifest doesn't match the index; try again later." }
    $files = @(($text | ConvertFrom-Json).files)
    foreach ($f in $files) {
        if ($f.path -match '(^/|\\|:|(^|/)\.\.(/|$)|//)') { throw "${PackId}: manifest has an unsafe path." }
    }
    $folder = Join-Path $AddOns $PackId
    $needed = @($files | Where-Object { -not (Test-Blob (Join-Path $folder $_.path) $_.sha256 ([long]$_.size)) })
    $blobs = @{}
    foreach ($f in $needed) { $blobs[$f.sha256] = [long]$f.size }
    if ($needed.Count) {
        Get-Blobs $Cache $blobs $PackId
        $uses = @{}
        foreach ($f in $needed) { $uses[$f.sha256] = 1 + [int]$uses[$f.sha256] }
        foreach ($f in $needed) {
            $dest = Join-Path $folder $f.path
            New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
            $blob = Join-Path $Cache $f.sha256
            $uses[$f.sha256]--
            # The cache sits in the AddOns folder, so the last use of a blob is a move, not a copy.
            if ($uses[$f.sha256] -eq 0) { Move-Item -LiteralPath $blob -Destination $dest -Force }
            else { Copy-Item -LiteralPath $blob -Destination $dest -Force }
        }
    }
    $keep = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($f in $files) { [void]$keep.Add([IO.Path]::GetFullPath((Join-Path $folder $f.path))) }
    Get-ChildItem -LiteralPath $folder -Recurse -File -Force |
        Where-Object { -not $keep.Contains($_.FullName) } |
        Remove-Item -Force
    Get-ChildItem -LiteralPath $folder -Recurse -Directory -Force | Sort-Object { $_.FullName.Length } -Descending |
        Where-Object { -not (Get-ChildItem -LiteralPath $_.FullName -Force) } |
        Remove-Item -Force
    $mb = [math]::Round((($blobs.Values) | Measure-Object -Sum).Sum / 1MB)
    Write-Host "installed $PackId ($($files.Count) files, $mb MB downloaded)"
}

$stateFile = Join-Path $AddOns '.hearthkit-spoken.json'
$cache = Join-Path $AddOns '.hearthkit-spoken-cache'
New-Item -ItemType Directory -Force -Path $cache | Out-Null
$state = @{}
if (Test-Path -LiteralPath $stateFile) {
    (Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $state[$_.Name] = $_.Value }
}

$index = Get-Signed "$($Base)index-v2.json" | ConvertFrom-Json
Install-SpokenAddon $cache $index
foreach ($packId in $Packs) {
    $entry = $index.packs.$packId
    $toc = Join-Path $AddOns "$packId\$packId.toc"
    if ($state[$packId] -eq $entry.rev -and (Test-Path -LiteralPath $toc)) {
        Write-Host "$packId already up to date"
        continue
    }
    $existing = Get-Item -LiteralPath (Join-Path $AddOns $packId) -Force -ErrorAction SilentlyContinue
    if ($existing -and $existing.LinkType) { Write-Host "skipped ${packId}: it is a link"; continue }
    Install-Pack $cache $packId $entry
    $state[$packId] = $entry.rev
    $state | ConvertTo-Json | Set-Content -LiteralPath $stateFile -Encoding UTF8
    # Blobs of a finished pack are in place; dropping them keeps the peak disk use to one pack.
    Get-ChildItem -LiteralPath $cache -File | Remove-Item -Force
}
Remove-Item -LiteralPath $cache -Recurse -Force -ErrorAction SilentlyContinue
