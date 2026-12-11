<#
.SYNOPSIS
Removes a product's resource containers.

.PARAMETER Product
Product name.

.PARAMETER Component
Components whose containers to remove. Defaults to all of the product's containers.

.EXAMPLE
Stop-LocalResource -Product example -Component ordersDb
#>
function Stop-LocalResource {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String[]]$Component
    )

    foreach ($resource in Get-LocalResourceStatus -Product $Product) {
        if ($Component -and $resource.Component -notin $Component) { continue }
        if ($PSCmdlet.ShouldProcess($resource.Name, 'Remove container')) {
            $null = Invoke-Docker -ArgumentList @('rm', '--force', '--volumes', $resource.Name) `
                -FailureMessage "Removing container '$($resource.Name)' failed."
        }
    }
}
