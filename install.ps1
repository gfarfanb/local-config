# Enable the repo's git hooks (post-commit -> sync-all).
$ErrorActionPreference = 'Stop'
git -C $PSScriptRoot config core.hooksPath hooks
Write-Host 'Installed git hooks (core.hooksPath=hooks)'

Write-Host 'Backing up existing nvim state...'
Move-Item $env:LOCALAPPDATA\nvim $env:LOCALAPPDATA\nvim.bak
Move-Item $env:LOCALAPPDATA\nvim-data $env:LOCALAPPDATA\nvim-data.bak

Write-Host 'Linking nvim config...'
try {
  New-Item -ItemType SymbolicLink -Path "$env:LOCALAPPDATA\nvim" -Target "$PSScriptRoot\nvim" | Out-Null
  Write-Host "Linked $env:LOCALAPPDATA\nvim -> $PSScriptRoot\nvim"
} catch {
  Write-Host 'Symlink failed; falling back to nvim/sync-nvim -v'
  & "$PSScriptRoot\nvim\sync-nvim" -v
}
