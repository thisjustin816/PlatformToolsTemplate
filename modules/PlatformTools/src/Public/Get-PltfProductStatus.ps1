<#
.SYNOPSIS
Lists a product's local resources that are running.

.DESCRIPTION
Asks each local binding module the product uses for the resources it runs for the product, including
resources kept with Start-PltfProduct -KeepResources.

.PARAMETER Product
Product name.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.PARAMETER AsJson
Returns the status as JSON.

.EXAMPLE
Get-PltfProductStatus -Product example
#>
function Get-PltfProductStatus {
    [CmdletBinding()]
    [OutputType([PSCustomObject], [String])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String]$ConfigRoot,

        [Switch]$AsJson
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    $status = @(foreach ($extension in Get-LocalExtension -Product $definition) {
            & "$($extension.Name)\Get-LocalResourceStatus" -Product $definition.Name
        })
    if ($AsJson) { return ConvertTo-Json -InputObject $status -Depth 5 }
    $status | Write-Output
}
