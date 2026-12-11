<#
.SYNOPSIS
Finds the configuration directory.

.DESCRIPTION
Uses ConfigRoot when given, then PLATFORMTOOLS_CONFIG, then the config directory of the repository
that holds this code, found by walking up to its template.psd1.
#>
function Resolve-ConfigRoot {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [String]$ConfigRoot
    )

    $candidate = if ($ConfigRoot) { $ConfigRoot } else { $env:PLATFORMTOOLS_CONFIG }
    if ($candidate) {
        $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($candidate)
        if (-not (Test-Path -LiteralPath $path -PathType Container)) {
            throw "Configuration directory '$path' does not exist."
        }
        return $path
    }

    $directory = [IO.DirectoryInfo]::new($PSScriptRoot)
    while ($directory) {
        if (Test-Path -LiteralPath (Join-Path $directory.FullName 'template.psd1') -PathType Leaf) {
            return Join-Path $directory.FullName 'config'
        }
        $directory = $directory.Parent
    }
    throw 'Cannot find the configuration directory. Pass -ConfigRoot or set PLATFORMTOOLS_CONFIG.'
}
