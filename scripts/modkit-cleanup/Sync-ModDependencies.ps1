<#
.SYNOPSIS
  Keeps a mod's dependency mods present in Game\Content\Mods\ so cross-mod
  Blueprint references resolve in the editor.

.DESCRIPTION
  The modkit's Mod Manager (FMistModManagerModule::CopySelectedModAssets) populates
  Game\Content\Mods\ with ONLY the mod you pick in the startup dialog; it deletes the
  individual .uasset files of every other mod and leaves the empty folder behind.
  A dependency copied in before launch is therefore wiped a few seconds after the
  editor starts, and any Blueprint importing e.g. /Game/Mods/<Dependency>/BP_Manager
  loads with a null class ("Can't find file"), which strips pins the moment you save.

  This script copies each dependency's assets from
      Saved\Mods\<Dep>\Assets\Mods\<Dep>\
  into
      Content\Mods\<Dep>\
  and can then WATCH that location, restoring the files whenever they get deleted.

  It only ever copies. It never deletes anything.

  Base-game assets a dependency modifies (Assets\Mist\...) are deliberately NOT copied:
  the mod you are editing must own those, otherwise you would silently revert its
  changes. Merge those by hand if both mods touch the same base asset.

.EXAMPLE
  .\Sync-ModDependencies.ps1
      One-shot copy. Run it while the editor is already up - handy after using the
      Mod Manager (package/cook/switch mod), which wipes dependencies again.
      Reindex the Content Browser afterwards with:
      py import unreal; unreal.AssetRegistryHelpers.get_asset_registry().scan_paths_synchronous(['/Game/Mods/<Dep>'], force_rescan=True)

.EXAMPLE
  .\Sync-ModDependencies.ps1 -WatchMinutes 10
      Copy, then restore the files within ~200ms of each wipe. Exits once the
      dependencies have been left alone for -QuietSeconds (default 45) - normally
      about a minute after the mod is picked - or as soon as the editor exits.
      -WatchMinutes is only a hard safety cap.
#>

[CmdletBinding()]
param(
    [string]   $ModkitRoot      = '',
    [string]   $Mod             = '',
    [string[]] $Dependency,
    [int]      $WatchMinutes    = 0,
    [int]      $QuietSeconds    = 45,
    [double]   $IntervalSeconds = 0.2,
    [switch]   $Quiet
)

$ErrorActionPreference = 'Stop'

# $PSScriptRoot is not reliably populated inside param() defaults when the script
# is launched as `powershell.exe -File <script>` from another process, which would
# silently resolve ModkitRoot to the drive root. Resolve it here instead.
if (-not $ModkitRoot) {
    $scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
    $ModkitRoot = (Resolve-Path (Join-Path $scriptDir '..')).Path
}

$SavedModsDir = Join-Path $ModkitRoot 'Game\Saved\Mods'
$ContentMods  = Join-Path $ModkitRoot 'Game\Content\Mods'

if (-not (Test-Path -LiteralPath $SavedModsDir)) {
    throw "Saved mods folder not found: $SavedModsDir (ModkitRoot=$ModkitRoot). Pass -ModkitRoot explicitly."
}

function Write-Info([string]$Message, [string]$Color = 'Gray') {
    if (-not $Quiet) { Write-Host $Message -ForegroundColor $Color }
}

# modinfo.json files are tens of KB and the watch loop runs several times a second,
# so parse results are cached and only re-read when the file itself changes.
$script:ModInfoCache = @{}

function Get-ModInfo([string]$FolderName) {
    $path = Join-Path $SavedModsDir "$FolderName\modinfo.json"
    if (-not (Test-Path -LiteralPath $path)) { return $null }

    $stamp = (Get-Item -LiteralPath $path).LastWriteTimeUtc.Ticks
    $hit   = $script:ModInfoCache[$path]
    if ($null -ne $hit -and $hit.Stamp -eq $stamp) { return $hit.Info }

    $info = $null
    try { $info = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json } catch { $info = $null }
    $script:ModInfoCache[$path] = [pscustomobject]@{ Stamp = $stamp; Info = $info }
    return $info
}

# --- Resolve dependency folder names ----------------------------------------
# Explicit -Dependency wins; otherwise map each steamId in the mod's
# modDependencies back to a folder under Saved\Mods by reading every modinfo.json.
function Resolve-Dependencies([string]$FolderName) {
    $info = Get-ModInfo $FolderName
    if ($null -eq $info) {
        throw "No modinfo.json for '$FolderName' under $SavedModsDir"
    }
    $ids = @($info.modDependencies)
    if ($ids.Count -eq 0) { return @() }

    $byId = @{}
    Get-ChildItem -LiteralPath $SavedModsDir -Directory | ForEach-Object {
        $other = Get-ModInfo $_.Name
        if ($null -ne $other -and $null -ne $other.steamId) {
            $byId[[string]$other.steamId] = $_.Name
        }
    }

    $resolved = @()
    foreach ($id in $ids) {
        $key = [string]$id
        if ($byId.ContainsKey($key)) {
            $resolved += $byId[$key]
        } else {
            Write-Warning "Dependency steamId $key is not present under $SavedModsDir - skipping."
        }
    }
    $resolved
}

# --- Copy one dependency's mod assets into Content --------------------------
# Returns the number of files actually written this pass.
function Sync-One([string]$DepFolder) {
    $src = Join-Path $SavedModsDir "$DepFolder\Assets\Mods\$DepFolder"
    $dst = Join-Path $ContentMods $DepFolder

    if (-not (Test-Path -LiteralPath $src)) {
        Write-Warning "No assets for dependency '$DepFolder' at $src - skipping."
        return 0
    }
    if (-not (Test-Path -LiteralPath $dst)) {
        New-Item -ItemType Directory -Path $dst -Force | Out-Null
    }

    $written = 0
    Get-ChildItem -LiteralPath $src -Recurse -File | ForEach-Object {
        $rel  = $_.FullName.Substring($src.Length).TrimStart('\', '/')
        $dest = Join-Path $dst $rel

        $needsCopy = $true
        if (Test-Path -LiteralPath $dest) {
            $existing = Get-Item -LiteralPath $dest
            if ($existing.Length -eq $_.Length -and $existing.LastWriteTimeUtc -eq $_.LastWriteTimeUtc) {
                $needsCopy = $false
            }
        }

        if ($needsCopy) {
            $parent = Split-Path -Parent $dest
            if (-not (Test-Path -LiteralPath $parent)) {
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
            }
            try {
                Copy-Item -LiteralPath $_.FullName -Destination $dest -Force
                $written++
            } catch {
                Write-Warning "Could not copy $rel : $($_.Exception.Message)"
            }
        }
    }
    return $written
}

# --- Work out which dependencies to keep alive this pass ---------------------
# Explicit -Dependency wins, then -Mod. With neither, auto-detect: any mod that
# the Mod Manager has populated under Content\Mods and that declares dependencies.
# Detection has to happen per pass, because Content\Mods is empty until the
# startup dialog finishes copying the selected mod in.
function Get-DepsForPass {
    if ($Dependency) { return @($Dependency) }
    if ($Mod)        { return @(Resolve-Dependencies $Mod) }

    if (-not (Test-Path -LiteralPath $ContentMods)) { return @() }

    $found = @()
    Get-ChildItem -LiteralPath $ContentMods -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        # Short-circuiting enumeration - do not list every file just to test emptiness.
        $hasFiles = $false
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($_.FullName, '*', 'AllDirectories')) {
                $hasFiles = $true
                break
            }
        } catch { $hasFiles = $false }

        if ($hasFiles) {
            $info = Get-ModInfo $_.Name
            if ($null -ne $info -and @($info.modDependencies).Count -gt 0) {
                $found += Resolve-Dependencies $_.Name
            }
        }
    }
    @($found | Select-Object -Unique)
}

# --- Main --------------------------------------------------------------------
$deps = @(Get-DepsForPass)

if ($deps.Count -gt 0) {
    Write-Info "Dependencies : $($deps -join ', ')"
    Write-Info "Target       : $ContentMods"
    $total = 0
    foreach ($d in $deps) {
        $n = Sync-One $d
        $total += $n
        Write-Info ("  {0,-24} {1} file(s) copied" -f $d, $n) 'Yellow'
    }
    Write-Info "Initial sync: $total file(s) copied." 'Cyan'
} else {
    Write-Info "No populated mod with dependencies found yet." 'Gray'
}

if ($WatchMinutes -le 0) {
    if ($deps.Count -gt 0) {
        Write-Info "If the editor is already running, refresh the Mods folder in the Content Browser." 'Cyan'
    }
    exit 0
}

# --- Watch loop ---------------------------------------------------------------
# The wipe is triggered by Mod Manager interactions, not by anything running on its
# own: picking a mod in the startup dialog runs CopySelectedModAssets, which deletes
# every other mod's .uasset files. So the danger window is startup, and it closes
# once the dependencies are back and the editor has loaded (and thereby locked) them.
#
# The loop therefore exits after a quiet period - no restore needed for
# QuietSeconds - rather than running for the whole of WatchMinutes, which acts only
# as a hard safety cap. Poll fast: the sooner the files are back, the better the
# chance the editor's asset registry scan sees them and lists them in the browser.
$deadline = (Get-Date).AddMinutes($WatchMinutes)
$sleepMs  = [int][Math]::Max(50, [Math]::Round($IntervalSeconds * 1000))

Write-Info ("Watching every {0}ms - exits after {1}s quiet, hard cap {2} (Ctrl+C to stop)..." -f `
    $sleepMs, $QuietSeconds, $deadline.ToString('HH:mm:ss')) 'Cyan'

$sawEditor       = $false
$announced       = @{}
$cachedDeps      = @($deps)
$nextDetect      = Get-Date
$nextEditorCheck = (Get-Date).AddSeconds(5)

# The quiet timer only starts once there is actually something to protect;
# before the mod is picked there is nothing to be quiet about.
$lastActivity = $null
if ($cachedDeps.Count -gt 0) { $lastActivity = Get-Date }

while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds $sleepMs
    $now = Get-Date

    # Keep re-detecting while we have nothing (the mod has not been picked yet),
    # then only occasionally, in case the selection changes mid-session.
    if ($cachedDeps.Count -eq 0 -or $now -ge $nextDetect) {
        $before     = $cachedDeps.Count
        $cachedDeps = @(Get-DepsForPass)
        $nextDetect = $now.AddSeconds(5)
        if ($before -eq 0 -and $cachedDeps.Count -gt 0) { $lastActivity = $now }
    }

    $restored = 0
    foreach ($d in $cachedDeps) {
        if (-not $announced.ContainsKey($d)) {
            Write-Info ("[{0}] tracking dependency {1}" -f $now.ToString('HH:mm:ss'), $d) 'Cyan'
            $announced[$d] = $true
        }
        $restored += (Sync-One $d)
    }
    if ($restored -gt 0) {
        Write-Info ("[{0}] restored {1} file(s)" -f (Get-Date -Format 'HH:mm:ss.fff'), $restored) 'Yellow'
        $lastActivity = $now
    }

    # Get-Process is comparatively expensive - do not run it on every fast tick.
    if ($now -ge $nextEditorCheck) {
        $nextEditorCheck = $now.AddSeconds(2)
        if (@(Get-Process UE4Editor -ErrorAction SilentlyContinue).Count -gt 0) {
            $sawEditor = $true
        } elseif ($sawEditor) {
            Write-Info "Editor exited - stopping watch." 'Green'
            break
        }
    }

    # Quiet-period exit: dependencies are in place and nothing has disturbed them.
    if ($null -ne $lastActivity -and ($now - $lastActivity).TotalSeconds -ge $QuietSeconds) {
        Write-Info ("Quiet for {0}s - dependencies are in place, stopping watch." -f $QuietSeconds) 'Green'
        break
    }
}

if ((Get-Date) -ge $deadline) {
    Write-Info "Hard cap of $WatchMinutes minute(s) reached - stopping watch." 'Yellow'
}
Write-Info "Done." 'Green'
