<#
.SYNOPSIS
  Starts the title with settings tuned for 8 GB NVIDIA RTX GPUs and 16 GB RAM.

.DESCRIPTION
  Builds target\<Build>\victory.exe if missing, applies verified 8 GB VRAM /
  16 GB RAM switches on top of the foxhound/VIctory-NVIDIA base, and launches
  the title with F1 settings menu and F3 stats panel available.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Exe,
    [switch]$SeriesX,
    [ValidateRange(0, 3)][int]$MipDrop = 1,
    [int]$BarMB = 512,
    [int]$CardBuffersMB = 1024,
    [int]$ThinThreads = 6,
    [switch]$Panel,
    [ValidateSet('release', 'diag')][string]$Build = 'release',
    [hashtable]$More = @{}
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$victory = Join-Path $repo "target\$Build\victory.exe"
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

$console = if ($SeriesX) { 'series-x' } else { 'series-s' }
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
    VICTORY_CARD_BUFFERS_MB          = "$CardBuffersMB"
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
    VICTORY_LEAVE_OUT                = '02384a60fda6f2d0,731a39171b568298,5dc3b25986622949,6f225b641c5b0708'
    VICTORY_PIPELINE_BOOK            = '1'
    VICTORY_FRAME_INTERVAL_US        = '1000'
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
if (-not $SeriesX) { $settings.VICTORY_CARD_ROOM_FOR_TARGETS_MB = '1536' }
if ($Panel)        { $settings.VICTORY_PANEL = '1' }
foreach ($k in $More.Keys) { $settings[$k] = [string]$More[$k] }

$keep = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR', 'VICTORY_STREAMLINE_DIR', 'VICTORY_LOG'
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin $keep } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }

Push-Location $repo
try {
    & $victory run $Exe --console $console --execute
} finally {
    Pop-Location
}
