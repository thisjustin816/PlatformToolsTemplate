<#
.SYNOPSIS
Stops a product's background run and removes its local resources.

.DESCRIPTION
Stops the services started with Start-PltfProduct -Background. Then removes the resources that each
local binding module the product uses runs for it, such as containers kept with
Start-PltfProduct -KeepResources or left by an interrupted run.

.PARAMETER Product
Product name.

.PARAMETER Component
Resources to remove. Defaults to all of the product's resources and stopping its background run. With
Component, the background run keeps going.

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
    $run = Get-RunRecord -Product $definition.Name
    if ($run -and -not $Component -and $PSCmdlet.ShouldProcess($definition.Name, 'Stop the background run')) {
        if ($run.State -in @('starting', 'running')) {
            if (-not $run.HostId) { throw "'$($definition.Name)' is still starting. Try again in a few seconds." }
            Stop-ProcessTree -ProcessId $run.HostId -Confirm:$false
        }
        Remove-Item -LiteralPath (Join-Path (Get-StateDirectory -Product $definition.Name) 'run.json') -Confirm:$false
    }
    foreach ($extension in Get-LocalExtension -Product $definition) {
        $stop = @{ Product = $definition.Name }
        if ($Component) { $stop.Component = $Component }
        if ($PSCmdlet.ShouldProcess($definition.Name, "Remove local resources through $($extension.Name)")) {
            & "$($extension.Name)\Stop-LocalResource" @stop -Confirm:$false
        }
    }
}
