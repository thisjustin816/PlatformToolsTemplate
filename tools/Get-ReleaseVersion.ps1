#Requires -Version 7.4
<#
.SYNOPSIS
Works out the version CI gives the current commit.

.DESCRIPTION
Takes the major and minor version from ReleaseLine in template.psd1 and adds the patch number after the
highest existing tag of that line, starting at 0. A commit that already has a tag of the line keeps it,
so running a release again does not use up a version. Needs the repository's tags to be fetched.

.PARAMETER RepositoryRoot
Repository to read.

.EXAMPLE
./tools/Get-ReleaseVersion.ps1
#>
[CmdletBinding()]
[OutputType([PSCustomObject])]
param(
    [String]$RepositoryRoot = (Split-Path -Path $PSScriptRoot -Parent)
)

$ErrorActionPreference = 'Stop'

$line = (Import-PowerShellDataFile -LiteralPath (Join-Path $RepositoryRoot 'template.psd1')).ReleaseLine
if ($line -notmatch '^\d+\.\d+$') { throw "ReleaseLine in template.psd1 must be major.minor, such as 0.1, not '$line'." }

$getPatch = {
    param($Arguments)
    $tags = & git -C $RepositoryRoot tag --list @Arguments
    if ($LASTEXITCODE) { throw 'Git could not list the tags.' }
    $tags | Where-Object { $_ -match "^v$([Regex]::Escape($line))\.(\d+)$" } | ForEach-Object { [Int32]$Matches[1] } |
        Sort-Object -Descending | Select-Object -First 1
}
$patch = & $getPatch @('--points-at', 'HEAD')
$isReleased = $null -ne $patch
if (-not $isReleased) {
    $latest = & $getPatch @()
    $patch = $null -eq $latest ? 0 : $latest + 1
}
[PSCustomObject]@{
    Version    = "$line.$patch"
    Tag        = "v$line.$patch"
    IsReleased = $isReleased
}
