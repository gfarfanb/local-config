# Sync pi config from this repo (source of truth) to ~/.pi/agent.
# Only copies changed/new files; leaves unrelated destination files untouched.
param(
    [Alias('v')]
    [switch]$Verbose
)
$ErrorActionPreference = 'Stop'

$srcRoot = $PSScriptRoot
$destRoot = if ($env:PI_AGENT_DIR) { $env:PI_AGENT_DIR } else { Join-Path $HOME '.pi\agent' }
$copied = 0
$unchanged = 0

foreach ($dir in 'agents', 'skills', 'extensions', 'prompts') {
    $src = Join-Path $srcRoot $dir
    if (-not (Test-Path -LiteralPath $src -PathType Container)) { continue }
    $dest = Join-Path $destRoot $dir
    New-Item -ItemType Directory -Force -Path $dest | Out-Null

    Get-ChildItem -LiteralPath $src -Recurse -File | ForEach-Object {
        $rel = $_.FullName.Substring($src.Length).TrimStart('\', '/')
        $target = Join-Path $dest $rel
        $targetDir = Split-Path -Parent $target
        if (-not (Test-Path -LiteralPath $targetDir)) {
            New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
        }
        $changed = -not (Test-Path -LiteralPath $target) -or
            (Get-FileHash -LiteralPath $_.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash
        if ($changed) {
            Copy-Item -LiteralPath $_.FullName -Destination $target -Force
            $copied++
            if ($Verbose) { Write-Host "$dir/$rel" }
        } else {
            $unchanged++
            if ($Verbose) { Write-Host "unchanged $dir/$rel" }
        }
    }
}

if ($Verbose) { Write-Host "synced: $copied copied, $unchanged unchanged" }
