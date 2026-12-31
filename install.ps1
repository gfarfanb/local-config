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
  Write-Host 'Symlink failed; falling back to nvim/sync-nvim.ps1 -v'
  & (Join-Path $PSScriptRoot 'nvim\sync-nvim.ps1') -Verbose
}
