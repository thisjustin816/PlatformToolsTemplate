<#
.SYNOPSIS
Returns the container name for a product's resource.
#>
function Get-ContainerName {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [Parameter(Mandatory)]
        [String]$Component
    )

    "platformtools-$Product-$Component".ToLowerInvariant()
}
