# Installs or updates Hearthkit, the QuestieDB data addon it reads, and Spoken with its English voice
# packs (about 2.4 GB; $env:SPOKEN = '0' skips it), for WoW Forever on Windows.
#   irm https://raw.githubusercontent.com/dncc89/hearthkit/main/install.ps1 | iex
# When the game isn't found, set WOW_DIR to the "World of Warcraft" folder (or WOW_ADDONS to the
# AddOns folder) first:  $env:WOW_DIR = 'D:\Games\World of Warcraft'; irm ... | iex
& {
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue' # Windows PowerShell downloads crawl while drawing progress
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Repo = 'dncc89/hearthkit'
$QuestieDBVersion = '1.1.11'

# Every World of Warcraft folder with a _forever_ install: from Battle.net's registry entries,
# then the usual folders on every drive.
function Find-Forever {
    $candidates = @()
    $keys = @(
        'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft',
        'HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft',
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\World of Warcraft'
    )
    foreach ($key in $keys) {
        $item = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        foreach ($path in @($item.InstallPath, $item.InstallLocation)) {
            if (-not $path) { continue }
            $path = $path.TrimEnd('\')
            # InstallPath names a flavor folder such as ...\World of Warcraft\_retail_
            if ((Split-Path $path -Leaf) -match '^_.*_$') { $path = Split-Path $path -Parent }
            $candidates += $path
        }
    }
    foreach ($drive in Get-PSDrive -PSProvider FileSystem) {
        foreach ($sub in 'Program Files (x86)\World of Warcraft', 'Program Files\World of Warcraft', 'World of Warcraft', 'Games\World of Warcraft', 'Games\Battle.net\World of Warcraft') {
            $candidates += Join-Path $drive.Root $sub
        }
    }
    $candidates |
        Where-Object { Test-Path -LiteralPath (Join-Path $_ '_forever_') -PathType Container } |
        ForEach-Object { (Resolve-Path -LiteralPath $_).Path } |
        Sort-Object -Unique
}

function Get-AddOnsFolder {
    if ($env:WOW_ADDONS) { return $env:WOW_ADDONS }
    if ($env:WOW_DIR) {
        if (-not (Test-Path -LiteralPath (Join-Path $env:WOW_DIR '_forever_'))) { throw "No _forever_ folder in WOW_DIR ($env:WOW_DIR)." }
        return Join-Path $env:WOW_DIR '_forever_\Interface\AddOns'
    }
    $found = @(Find-Forever)
    if ($found.Count -eq 0) {
        throw "Couldn't find WoW Forever. Set WOW_DIR to your World of Warcraft folder and rerun: `$env:WOW_DIR = 'D:\Games\World of Warcraft'"
    }
    if ($found.Count -gt 1) {
        throw "Found more than one WoW Forever install: $($found -join ', '). Set WOW_DIR to one of them and rerun."
    }
    Join-Path $found[0] '_forever_\Interface\AddOns'
}

# Replaces $Name in the AddOns folder with $Source; a linked folder (a development checkout) is left alone.
function Install-Folder($AddOns, $Name, $Source) {
    $dest = Join-Path $AddOns $Name
    $existing = Get-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
    if ($existing -and $existing.LinkType) {
        Write-Host "skipped ${Name}: $dest is a link"
        return $false
    }
    if ($existing) { Remove-Item -LiteralPath $dest -Recurse -Force }
    Copy-Item -LiteralPath $Source -Destination $dest -Recurse
    $true
}

$addOns = Get-AddOnsFolder
New-Item -ItemType Directory -Force -Path $addOns | Out-Null
Write-Host "AddOns folder: $addOns"

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('hearthkit-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/$Repo/archive/refs/heads/main.zip" -OutFile "$tmp\hearthkit.zip"
    Expand-Archive -Path "$tmp\hearthkit.zip" -DestinationPath "$tmp\hearthkit"
    if (Install-Folder $addOns 'Hearthkit' "$tmp\hearthkit\hearthkit-main\Hearthkit") {
        $version = (Select-String -Path (Join-Path $addOns 'Hearthkit\Hearthkit.toc') -Pattern '^## Version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()
        Write-Host "installed Hearthkit $version"
    }

    $toc = Join-Path $addOns 'QuestieDB\QuestieDB_Forever.toc'
    $current = (Test-Path -LiteralPath $toc) -and (Select-String -Path $toc -Pattern "^## Version: $([regex]::Escape($QuestieDBVersion))\s*$" -Quiet)
    if ($current) {
        Write-Host "QuestieDB $QuestieDBVersion already installed"
    } else {
        $url = "https://github.com/Questie/QuestieDB/releases/download/v$QuestieDBVersion/QuestieDB-$QuestieDBVersion-Forever.zip"
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$tmp\QuestieDB.zip"
        Expand-Archive -Path "$tmp\QuestieDB.zip" -DestinationPath "$tmp\questiedb"
        if (Install-Folder $addOns 'QuestieDB' "$tmp\questiedb\QuestieDB") { Write-Host "installed QuestieDB $QuestieDBVersion" }
    }
    # Spoken from its pack server (spoken.ps1, shipped in the repo), unless SPOKEN=0 or Spoken Manager
    # looks after this folder (its .spoken-manager folder); SPOKEN=force installs over the Manager's.
    # Run as a script block: the execution policy blocks .ps1 files, not code piped to iex.
    $spoken = if ($env:SPOKEN) { $env:SPOKEN } else { '1' }
    if ($spoken -eq '0') {
        Write-Host 'skipped Spoken (SPOKEN=0)'
    } elseif ((Test-Path -LiteralPath (Join-Path $addOns '.spoken-manager')) -and $spoken -ne 'force') {
        Write-Host 'skipped Spoken: Spoken Manager installs it here (SPOKEN=force to install anyway)'
    } else {
        $spokenScript = Get-Content -LiteralPath "$tmp\hearthkit\hearthkit-main\spoken.ps1" -Raw
        & ([scriptblock]::Create($spokenScript)) -AddOns $addOns
    }
    Write-Host 'Done. Restart the game if it is running.'
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
}
