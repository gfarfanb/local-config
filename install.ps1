# Enable the repo's git hooks (post-commit -> sync-all).
$ErrorActionPreference = 'Stop'
git -C $PSScriptRoot config core.hooksPath hooks
Write-Host 'Installed git hooks (core.hooksPath=hooks)'
