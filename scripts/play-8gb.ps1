<#
.SYNOPSIS
  Starts the title with FAYCAL FASSI NVIDIA settings tuned for 8 GB RTX GPUs
  (RTX 30/40/50) with DLSS Super Resolution and RTX 40/50 DLSS Frame Generation.

.DESCRIPTION
  Builds target\<Build>\victory.exe if missing, applies verified 8 GB VRAM /
  6-core CPU switches on top of VIctory-NVIDIA + foxhound, auto-discovers NVIDIA
  Streamline DLLs (%LOCALAPPDATA%\victory\nvidia-sdk or .\nvidia-sdk), honours
  saved F1 menu choices in victory-settings.txt, and launches the title with
  F1 live settings menu and F3 stats panel available.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Exe,
    [string]$VictoryExe = '',
    [switch]$SeriesX,
    [ValidateSet('1440', '1080to1440', '4k')][string]$Res = '1440',
    [ValidateSet('off', 'dlaa', 'quality', 'balanced', 'performance')][string]$Dlss = 'quality',
    [switch]$FrameGen,
    [ValidateRange(2, 6)][int]$FrameGenX = 4,
    [switch]$NoFrameGenReady,
    [ValidateSet('auto', 'dlss', 'fsr')][string]$FgType = 'auto',
    [ValidateRange(1, 1000)][int]$Fps = 1000,
    [ValidateRange(0, 3)][int]$MipDrop = 1,
    [int]$BarMB = 512,
    [int]$CardBuffersMB = 0,
    [int]$ThinThreads = 8,
    [switch]$Panel,
    [switch]$Preload,
    [ValidateSet('release', 'diag')][string]$Build = 'release',
    [hashtable]$More = @{}
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$preloadWanted = $Preload -or $env:VICTORY_PRELOAD -eq '1'

# Apply any F1 menu choices saved in victory-settings.txt
$menuFile = Join-Path $repo 'victory-settings.txt'
$menu = [ordered]@{}
if (Test-Path -LiteralPath $menuFile) {
    foreach ($line in Get-Content -LiteralPath $menuFile) {
        if ($line -match '^\s*(VICTORY_[A-Z0-9_]+)\s*=(.*)$') {
            $menu[$Matches[1]] = $Matches[2].Trim()
        }
    }
}

$seriesS = -not $SeriesX
if ($menu.Contains('VICTORY_MENU_CONSOLE')) { $seriesS = $menu['VICTORY_MENU_CONSOLE'] -eq 'series-s' }
if ($menu['VICTORY_MENU_RES'] -in '1440', '1080to1440', '4k') { $Res = $menu['VICTORY_MENU_RES'] }
if ($menu['VICTORY_MENU_DLSS'] -in 'off', 'dlaa', 'quality', 'balanced', 'performance') { $Dlss = $menu['VICTORY_MENU_DLSS'] }
$timesWanted = $FrameGenX
if ($menu.Contains('VICTORY_MENU_FRAMEGEN')) {
    $FrameGen = $menu['VICTORY_MENU_FRAMEGEN'] -match '^[1-6]$'
    if ($menu['VICTORY_MENU_FRAMEGEN'] -match '^[2-6]$') { $timesWanted = [int]$menu['VICTORY_MENU_FRAMEGEN'] }
}
if ($menu['VICTORY_MENU_FG_TYPE'] -in 'auto', 'dlss', 'fsr') { $FgType = $menu['VICTORY_MENU_FG_TYPE'] }
$fpsWanted = $Fps
if ($menu['VICTORY_MENU_FPS'] -match '^\d+$' -and [int]$menu['VICTORY_MENU_FPS'] -ge 1 -and [int]$menu['VICTORY_MENU_FPS'] -le 1000) {
    $fpsWanted = [int]$menu['VICTORY_MENU_FPS']
}

$effectiveCardBuffersMB = if ($CardBuffersMB -gt 0) {
    $CardBuffersMB
} elseif ($FrameGen) {
    896
} else {
    1024
}

$console = if ($seriesS) { 'series-s' } else { 'series-x' }
$settings = [ordered]@{
    VICTORY_THIN                     = '1'
    VICTORY_THIN_THREADS             = "$ThinThreads"
    VICTORY_JOIN_PARTS               = '8'
    VICTORY_RELAY                    = '2'
    VICTORY_RELAY_COPY               = '1'
    VICTORY_WIDE_BACK                = '1'
    VICTORY_CARD_REHASH_RUNS         = '1'
    VICTORY_JOIN_COPIES              = '1'
    VICTORY_CARD_STEPS               = '2'
    VICTORY_CARD_AWAKE               = '1'
    VICTORY_CARD_BUFFERS_MIN_KB      = '64'
    VICTORY_CARD_BUFFERS_MB          = "$effectiveCardBuffersMB"
    VICTORY_INDIRECT_WINDOW          = '1'
    VICTORY_INDIRECT_BATCH           = '2'
    VICTORY_UPLOAD_AHEAD             = '1'
    VICTORY_SHOW_AFTER               = '1'
    VICTORY_MAP_THREADS              = '1'
    VICTORY_WC_NO_BACK               = '1'
    VICTORY_WC_NO_BACK_MIN_KB        = '1024'
    VICTORY_SOFT_VIEWS               = 'copies'
    VICTORY_TEXTURE_POOL             = '1'
    VICTORY_RIPE_BLOCKS              = '0'
    VICTORY_TEXTURE_NO_WAIT          = '1'
    VICTORY_TEXTURE_CATCHUP          = '0'
    VICTORY_TEXTURE_STAGE_MS         = '16'
    VICTORY_LEVELS_ON_DEMAND         = '0'
    VICTORY_PRELUDE_UPLOADS          = '1'
    VICTORY_SHOW_NEW_LATER           = '1'
    VICTORY_POOL_SMALL               = '0'
    VICTORY_TABLED_REREAD            = '1'
    VICTORY_QUEUE_HOST_TEXTURES      = '0'
    VICTORY_HEAP_SYNC_FIRST          = '1'
    VICTORY_SYNC_IN_PLACE            = '1'
    VICTORY_SPANS_QUICK              = '1'
    VICTORY_SYNC_FINE                = '1'
    VICTORY_HEAP_SYNC_AT_SUBMIT      = '1'
    VICTORY_AMBIENT                  = '0.8'
    VICTORY_AMBIENT_AIR              = '1.5'
    VICTORY_AMBIENT_SPECULAR         = '1'
    VICTORY_EARLY_DEPTH              = '1'
    VICTORY_LEAVE_OUT                = '02384a60fda6f2d0,731a39171b568298'
    VICTORY_PIPELINE_BOOK            = '1'
    VICTORY_DYNAMIC_WAIT             = '1'
    VICTORY_DYNAMIC_SLOTS            = '524288'
    VICTORY_TEXTURE_MIP_DROP         = "$MipDrop"
    VICTORY_WINDOWS_BAR_MB           = "$BarMB"
    VICTORY_MAX_PRELUDES             = '32'
    VICTORY_TEXTURE_ROOM_PERCENT     = '90'
    VICTORY_COPY_BESIDE              = '1'
    VICTORY_STORE_BESIDE             = '1'
    VICTORY_UNDER_WRITES_RUNS        = '16384'
    VICTORY_GPU_BACK_MAX_KB          = '1024'
}
if ($seriesS) {
    $settings.VICTORY_CARD_ROOM_FOR_TARGETS_MB = '1536'
} else {
    if ($Res -eq '1440') { $settings.VICTORY_NATIVE_1440P = '1' }
    elseif ($Res -eq '1080to1440') { $settings.VICTORY_RENDER_1080P = '1' }
}

# Locate NVIDIA Streamline SDK (%LOCALAPPDATA%\victory\nvidia-sdk or repo .\nvidia-sdk)
$slCandidates = @()
if ($env:VICTORY_STREAMLINE_DIR) { $slCandidates += $env:VICTORY_STREAMLINE_DIR }
if ($env:LOCALAPPDATA) { $slCandidates += (Join-Path $env:LOCALAPPDATA 'victory\nvidia-sdk\Streamline\bin\x64') }
$slCandidates += (Join-Path $repo 'nvidia-sdk\Streamline\bin\x64')
$sl = $slCandidates | Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ 'sl.interposer.dll')) } | Select-Object -First 1

if ($Dlss -ne 'off') {
    if ($sl) {
        $settings.VICTORY_DLSS = '1'
        $settings.VICTORY_DLSS_MODE = $Dlss
        $settings.VICTORY_STREAMLINE_DIR = $sl
        if ($FrameGen) {
            $settings.VICTORY_FRAMEGEN = '1'
            $settings.VICTORY_FRAMEGEN_X = [string]$timesWanted
        } elseif (-not $NoFrameGenReady) {
            $settings.VICTORY_FRAMEGEN = '1'
            $settings.VICTORY_FRAMEGEN_X = '0'
        }
        if ($settings.VICTORY_FRAMEGEN -eq '1') {
            # On 8 GB cards (~7.0 GB WDDM budget), reserve enough local VRAM for DLSS + MFG.
            $settings.VICTORY_TEXTURE_ROOM_PERCENT = if ($FrameGen) { '75' } else { '84' }
        }
    } else {
        Write-Host 'No NVIDIA Streamline DLLs found: running without DLSS and frame generation.'
        Write-Host 'Run .\Get-NVIDIA-DLSS.cmd once (or `victory.exe get-dlss`) to fetch them from NVIDIA.'
    }
}

if ($FgType -ne 'dlss' -and ($FrameGen -or -not $NoFrameGenReady)) {
    $fx = if ($env:VICTORY_FIDELITYFX_DIR) { $env:VICTORY_FIDELITYFX_DIR } else { Join-Path $repo 'amd-sdk\FidelityFX\bin' }
    $settings.VICTORY_FSR_FRAMEGEN = '1'
    $settings.VICTORY_FIDELITYFX_DIR = $fx
    if ($FgType -eq 'fsr') { $settings.Remove('VICTORY_FRAMEGEN') }
    if (-not $settings.Contains('VICTORY_FRAMEGEN_X')) {
        $settings.VICTORY_FRAMEGEN_X = if ($FrameGen) { [string]$timesWanted } else { '0' }
    }
    if ($settings.VICTORY_TEXTURE_ROOM_PERCENT -eq '90') {
        $settings.VICTORY_TEXTURE_ROOM_PERCENT = if ($FrameGen) { '75' } else { '84' }
    }
}

if ($fpsWanted -gt 0) {
    $settings.VICTORY_FRAME_INTERVAL_US = [string][int][math]::Round(1000000 / $fpsWanted)
}
if ($Panel) { $settings.VICTORY_PANEL = '1' }

foreach ($k in $menu.Keys) {
    if ($k -like 'VICTORY_MENU_*') { continue }
    if ($menu[$k]) { $settings[$k] = $menu[$k] } else { $settings.Remove($k) }
}
foreach ($k in $More.Keys) { $settings[$k] = [string]$More[$k] }

# Populate menu state so F1 reflects active settings and can save/restart cleanly
$settings.VICTORY_MENU_CONSOLE = $console
$settings.VICTORY_MENU_RES = $Res
$settings.VICTORY_MENU_DLSS = if ($settings.VICTORY_DLSS -eq '1') { $Dlss } else { 'off' }
$settings.VICTORY_MENU_FRAMEGEN = if ($settings.VICTORY_FRAMEGEN -eq '1' -or $settings.VICTORY_FSR_FRAMEGEN -eq '1') { [string]$settings.VICTORY_FRAMEGEN_X } else { '0' }
$settings.VICTORY_MENU_FG_TYPE = $FgType
$settings.VICTORY_MENU_FPS = [string]$fpsWanted
$settings.VICTORY_MENU_FILE = $menuFile
$settings.VICTORY_MENU_PLAY = $MyInvocation.MyCommand.Path
$settings.VICTORY_MENU_ARGS = "-Exe '$($Exe -replace "'", "''")'$(if ($VictoryExe) { " -VictoryExe '$($VictoryExe -replace "'", "''")'" }) -Build $Build$(if ($SeriesX) { ' -SeriesX' })$(if ($NoFrameGenReady) { ' -NoFrameGenReady' })"

$exeDir = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Exe))
$victory = if ($VictoryExe) {
    $VictoryExe
} elseif ($Build -eq 'release' -and (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'victory.exe'))) {
    Join-Path $PSScriptRoot 'victory.exe'
} elseif (-not (Test-Path -LiteralPath (Join-Path $repo "target\$Build\victory.exe")) -and $Build -eq 'release' -and (Test-Path -LiteralPath (Join-Path $exeDir 'victory.exe'))) {
    Join-Path $exeDir 'victory.exe'
} else {
    Join-Path $repo "target\$Build\victory.exe"
}
if (-not (Test-Path -LiteralPath $victory)) {
    Write-Host "Building $victory ..."
    Push-Location $repo
    try {
        if ($Build -eq 'diag') {
            cargo build --locked --profile diag -p victory --features diagnostics
        } else {
            cargo build --release --locked -p victory
        }
    } finally {
        Pop-Location
    }
    if (-not (Test-Path -LiteralPath $victory)) { throw "Build failed: $victory not found." }
}
if (-not (Test-Path -LiteralPath $Exe)) { throw "Title executable not found: $Exe" }
$workDir = if (Test-Path -LiteralPath (Join-Path $exeDir 'victory.toml')) { $exeDir } else { $repo }

$keep = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR', 'VICTORY_STREAMLINE_DIR', 'VICTORY_FIDELITYFX_DIR', 'VICTORY_LOG'
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $keep } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }

$logs = Join-Path $env:LOCALAPPDATA 'victory\logs'
New-Item -ItemType Directory -Force $logs | Out-Null
$log = Join-Path $logs ('faycal-nvidia-8gb-{0:yyyyMMdd-HHmmss}-{1}.log' -f (Get-Date), $PID)
$header = "# console=$console build=$Build preload=$preloadWanted switches: " + (($settings.GetEnumerator() | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join ' ')
[IO.File]::WriteAllText($log, "$header`r`n", [Text.UTF8Encoding]::new($false))
Write-Host "Log: $log"

# Native executables write tracing INFO lines to stderr; in Windows PowerShell 5.1
# `$ErrorActionPreference = 'Stop'` turns stderr with `2>&1` into a terminating
# NativeCommandError. Use VICTORY_LOG_FILE natively and 'Continue' for child processes.
$ErrorActionPreference = 'Continue'
Push-Location $workDir
try {
    if ($preloadWanted) {
        Remove-Item Env:VICTORY_LOG_FILE -ErrorAction SilentlyContinue
        Write-Host 'Preloading shaders before starting the game ...'
        $began = Get-Date
        & $victory preload ([IO.Path]::GetDirectoryName($Exe))
        $mins = ((Get-Date) - $began).TotalMinutes
        $msg = "Preload finished in $([math]::Round($mins, 1)) min. Starting the game."
        [IO.File]::AppendAllText($log, "# $msg`r`n", [Text.UTF8Encoding]::new($false))
        Write-Host $msg
    }
    $env:VICTORY_LOG_FILE = $log
    & $victory run $Exe --console $console --execute
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
