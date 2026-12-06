<#
.SYNOPSIS
    Aplica ou reverte o patch mínimo de hooks de localização no DynamicTooltipsForever.
.EXAMPLE
    .\scripts\apply-upstream-patch.ps1 -TargetDir "E:\projects\wow-addons\DynamicTooltipsForever"
    .\scripts\apply-upstream-patch.ps1 -TargetDir "E:\projects\wow-addons\DynamicTooltipsForever" -Revert
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetDir,
    [switch]$Revert
)

$ErrorActionPreference = "Stop"
$patchFile = Join-Path $PSScriptRoot "..\patches\upstream-locale-hooks.patch"
$files = @("Core.lua", "Scaling.lua", "DynamicTooltipsForever.lua")

if (-not (Test-Path $TargetDir)) {
    throw "Diretório não encontrado: $TargetDir"
}

if ($Revert) {
    foreach ($f in $files) {
        $full = Join-Path $TargetDir $f
        $bak = "$full.dtfptbr.bak"
        if (Test-Path $bak) {
            Copy-Item -Path $bak -Destination $full -Force
            Remove-Item -Path $bak -Force
            Write-Host "Restaurado: $f" -ForegroundColor Green
        } else {
            Write-Host "Backup não encontrado para $f (pulando)." -ForegroundColor Yellow
        }
    }
    exit 0
}

# Verifica se já está aplicado
$corePath = Join-Path $TargetDir "Core.lua"
if ((Get-Content $corePath -Raw) -match "DT\.LocaleHookVersion") {
    Write-Host "Patch já está aplicado em $TargetDir." -ForegroundColor Cyan
    exit 0
}

# Cria backups antes de aplicar
foreach ($f in $files) {
    $full = Join-Path $TargetDir $f
    $bak = "$full.dtfptbr.bak"
    if (-not (Test-Path $bak)) {
        Copy-Item -Path $full -Destination $bak -Force
    }
}

Push-Location $TargetDir
try {
    & git apply --ignore-whitespace $patchFile
    if ($LASTEXITCODE -ne 0) {
        throw "git apply falhou com código $LASTEXITCODE. Os backups .dtfptbr.bak foram preservados."
    }
    Write-Host "Patch aplicado com sucesso em $TargetDir (Modo Hook Limpo habilitado)." -ForegroundColor Green
} finally {
    Pop-Location
}
