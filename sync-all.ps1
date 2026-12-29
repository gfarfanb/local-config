# Sync all local-config artifacts to their runtime locations.
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'pi\sync-pi.ps1')
