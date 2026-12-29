# Sync all local-config artifacts to their runtime locations.
param(
    [Alias('v')]
    [switch]$Verbose
)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'pi\sync-pi.ps1') @PSBoundParameters
