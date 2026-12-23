<#
.SYNOPSIS
Writes a background run's record. Does nothing for a foreground run, which has no record.
#>
function Save-RunRecord {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Collections.IDictionary]$Record
    )

    if (-not $Record) { return }
    Write-StateFile -Path (Join-Path (Get-StateDirectory -Product $Record.Product) 'run.json') -Value $Record
}
