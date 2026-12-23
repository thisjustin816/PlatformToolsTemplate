<#
.SYNOPSIS
Lists the configured products.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.EXAMPLE
Get-PltfProductName
#>
function Get-PltfProductName {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [String]$ConfigRoot
    )

    $directory = Join-Path (Resolve-ConfigRoot -ConfigRoot $ConfigRoot) 'products'
    Get-ChildItem -LiteralPath $directory -Filter '*.psd1' -File | Sort-Object -Property BaseName |
        ForEach-Object { $_.BaseName }
}
