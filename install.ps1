# Enable the repo's git hooks (post-commit -> sync-all).
$ErrorActionPreference = 'Stop'
git -C $PSScriptRoot config core.hooksPath hooks
Write-Host 'Installed git hooks (core.hooksPath=hooks)'

Write-Host 'Backing up existing nvim state...'
foreach ($name in 'nvim', 'nvim-data') {
  $src = Join-Path $env:LOCALAPPDATA $name
  if (Test-Path -LiteralPath $src) {
    Move-Item -LiteralPath $src -Destination "$src.bak" -Force
  }
}

Write-Host 'Linking nvim config...'
try {
  New-Item -ItemType SymbolicLink -Path "$env:LOCALAPPDATA\nvim" -Target "$PSScriptRoot\nvim" | Out-Null
  Write-Host "Linked $env:LOCALAPPDATA\nvim -> $PSScriptRoot\nvim"
} catch {
  Write-Host 'Symlink failed. Create it manually with:'
  Write-Host ('  New-Item -ItemType SymbolicLink -Path "' + (Join-Path $env:LOCALAPPDATA 'nvim') + '" -Target "' + (Join-Path $PSScriptRoot 'nvim') + '"')
  $reply = Read-Host 'Proceed with fallback nvim/sync-nvim.ps1 -Verbose? [y/N]'
  if ($reply -match '^[yY]') {
    & (Join-Path $PSScriptRoot 'nvim\sync-nvim.ps1') -Verbose
  } else {
    Write-Host 'Skipping fallback; continuing normally.'
  }
}
