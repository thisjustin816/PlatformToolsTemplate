<#
.SYNOPSIS
Remembers a product as the last one used, along with any of its choices that are given.
#>
function Save-MenuChoice {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [Collections.IDictionary]$Choice = @{}
    )

    $saved = Get-MenuChoice
    $saved.LastProduct = $Product
    $kept = $saved.Products[$Product] ?? @{}
    foreach ($entry in $Choice.GetEnumerator()) { $kept[$entry.Key] = $entry.Value }
    $saved.Products[$Product] = $kept
    Write-StateFile -Path (Join-Path (Get-StateDirectory) 'menu.json') -Value $saved
}
