<#
.SYNOPSIS
Removes a product's local resources.

.DESCRIPTION
Removes the resources that each local binding module the product uses runs for it, such as
containers kept with Start-PltfProduct -KeepResources or left by an interrupted run.

.PARAMETER Product
Product name.

.PARAMETER Component
Resources to remove. Defaults to all of the product's resources.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.EXAMPLE
Stop-PltfProduct -Product example
#>
function Stop-PltfProduct {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String[]]$Component,

        [String]$ConfigRoot
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    foreach ($extension in Get-LocalExtension -Product $definition) {
        $stop = @{ Product = $definition.Name }
        if ($Component) { $stop.Component = $Component }
        if ($PSCmdlet.ShouldProcess($definition.Name, "Remove local resources through $($extension.Name)")) {
            & "$($extension.Name)\Stop-LocalResource" @stop -Confirm:$false
        }
    }
}
