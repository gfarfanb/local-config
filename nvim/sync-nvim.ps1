# Sync nvim config from this repo (source of truth) to ~/.config/nvim.
# Only copies changed/new files; leaves unrelated destination files untouched.
param(
    [Alias('v')]
    [switch]$Verbose
)
$ErrorActionPreference = 'Stop'

$srcRoot = $PSScriptRoot
$destRoot = if ($env:NVIM_CONFIG_DIR) { $env:NVIM_CONFIG_DIR }
    elseif ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'nvim' }
    else { Join-Path $HOME '.config\nvim' }
$destItem = Get-Item -LiteralPath $destRoot -Force -ErrorAction SilentlyContinue
if ($destItem -and $destItem.LinkType) { exit 0 }

$copied = 0
$unchanged = 0

Get-ChildItem -LiteralPath $srcRoot -Recurse -File | ForEach-Object {
    $rel = $_.FullName.Substring($srcRoot.Length).TrimStart('\', '/')
    $target = Join-Path $destRoot $rel
    $targetDir = Split-Path -Parent $target
    if (-not (Test-Path -LiteralPath $targetDir)) {
        New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
    }
    $changed = -not (Test-Path -LiteralPath $target) -or
        (Get-FileHash -LiteralPath $_.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash
    if ($changed) {
        Copy-Item -LiteralPath $_.FullName -Destination $target -Force
        $copied++
        if ($Verbose) { Write-Host $rel }
    } else {
        $unchanged++
        if ($Verbose) { Write-Host "unchanged $rel" }
    }
}

if ($Verbose) { Write-Host "synced: $copied copied, $unchanged unchanged" }
