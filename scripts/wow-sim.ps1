<#
.SYNOPSIS
    Executa o Osso/wow-ui-sim com DynamicTooltipsForever + DynamicTooltipsForever_ptBR montados juntos.
.EXAMPLE
    .\scripts\wow-sim.ps1 -NoSavedVars lua-errors
    .\scripts\wow-sim.ps1 -NoSavedVars run-tests DynamicTooltipsForever_ptBR
#>
[CmdletBinding(PositionalBinding = $false)]
param(
    [switch]$NoSavedVars,
    [string]$OriginalAddonDir = "E:\projects\wow-addons\DynamicTooltipsForever",
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$SimArgs
)

$ErrorActionPreference = "Stop"

$simBin = if ($env:WOW_SIM_BIN) { $env:WOW_SIM_BIN } else { "E:\projects\wow-addons\WowSim\wow-sim.exe" }
if (-not (Test-Path $simBin)) {
    throw "wow-sim.exe não encontrado em $simBin"
}
if (-not (Test-Path $OriginalAddonDir)) {
    throw "DynamicTooltipsForever original não encontrado em $OriginalAddonDir"
}

$ptbrAddonDir = Join-Path $PSScriptRoot "..\DynamicTooltipsForever_ptBR"
$stageRoot = Join-Path $env:TEMP "dtf-ptbr-sim-addons"

if (-not (Test-Path $stageRoot)) {
    New-Item -ItemType Directory -Path $stageRoot -Force | Out-Null
}

function Ensure-Junction([string]$linkPath, [string]$targetPath) {
    if (Test-Path $linkPath) {
        Remove-Item -Path $linkPath -Force -Recurse
    }
    New-Item -ItemType Junction -Path $linkPath -Target (Resolve-Path $targetPath) | Out-Null
}

Ensure-Junction (Join-Path $stageRoot "DynamicTooltipsForever") $OriginalAddonDir
Ensure-Junction (Join-Path $stageRoot "DynamicTooltipsForever_ptBR") $ptbrAddonDir

$env:WOW_SIM_NO_SOUND = "1"

$argsList = @("--addons-path", $stageRoot, "--allow-ui-version-mismatch")
if ($NoSavedVars) {
    $argsList += "--no-saved-vars"
}
if ($SimArgs) {
    $argsList += $SimArgs
}

& $simBin @argsList
exit $LASTEXITCODE
