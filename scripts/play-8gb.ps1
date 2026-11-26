# Starts the title with the settings this fork is measured with on an 8 GB NVIDIA card and 16 GB of RAM.
#   scripts\play-8gb.ps1 -Exe <path of your own copy's executable> [-SeriesX] [-More @{VICTORY_X='1'}]
# Build first:  cargo build --profile diag -p victory --features diagnostics
# Resizable BAR on in the BIOS is recommended (memory windows then go to video memory); without it they stay in PC memory.
param(
    [Parameter(Mandatory)][string]$Exe,
    [switch]$SeriesX,
    [ValidateSet('diag', 'release')][string]$Build = 'diag',
    [hashtable]$More = @{}
)
$on = 'INDIRECT_GATHER', 'INDIRECT_SINGLE', 'MONITOR_FENCE_WAIT', 'COPY_PLAIN', 'JOIN_PARTS', 'BACK_OWN_VIEW', 'ASYNC_SUBMIT',
      'QUEUE2', 'TEXTURE_NO_WAIT', 'WAVE_PAIRS', 'CARD_HASH_WIDE', 'INDIRECT_WINDOW',
      'PORT_DESCRIPTORS', 'UNDER_WIDE', 'LAND', 'PORT_GUARD', 'HOIST_CLAMPS', 'ASYNC_PRESENT',
      'SCRATCH_BAR', 'SEND_BAR', 'WINDOW_REUSE', 'WATCH_RESERVATION'
$settings = @{
    VICTORY_FPS_COUNTER = '0'; VICTORY_TEXTURE_DROP_MIPS = '1'; VICTORY_TEXTURE_BUDGET_MB = '4096'
    VICTORY_WINDOWS_BAR_MB = '1024'; VICTORY_WINDOWS_BAR_RESERVE_MB = '1024'; VICTORY_PORT_DESCRIPTORS_CHECK = '0'
}
foreach ($n in $on) { $settings["VICTORY_$n"] = '1' }
foreach ($k in $More.Keys) { $settings[$k] = $More[$k] }

$victory = Join-Path $PSScriptRoot "..\target\$Build\victory.exe"
if (-not (Test-Path $victory)) { Write-Host "No $victory. Build it first."; exit 1 }
if (-not (Test-Path $Exe)) { Write-Host "No $Exe."; exit 1 }
# Settings left over from other forks in this window go first (paths stay).
$paths = 'VICTORY_CONFIG', 'VICTORY_GAME_DIR', 'VICTORY_CACHE_DIR', 'VICTORY_DATA_DIR'
Get-ChildItem Env:VICTORY_* | Where-Object { $_.Name -notin $paths } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
foreach ($k in $settings.Keys) { Set-Item "Env:$k" $settings[$k] }
$console = if ($SeriesX) { 'series-x' } else { 'series-s' }
& $victory run (Resolve-Path $Exe).Path --execute --console $console
