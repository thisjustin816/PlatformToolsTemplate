<#
.SYNOPSIS
Returns the local binding modules a product uses.
#>
function Get-LocalExtension {
    [CmdletBinding()]
    [OutputType([Management.Automation.PSModuleInfo])]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product
    )

    $names = @($Product.Components.Values |
            Where-Object { $_.Kind -eq 'resource' -and $_.Bindings.local } |
            ForEach-Object { $_.Bindings.local.Using } |
            Sort-Object -Unique)
    foreach ($name in $names) { Find-PltfExtension -Kind Local -Name $name }
}
