<#
.SYNOPSIS
Runs a build or test action on service components through their stack providers.
#>
function Invoke-ComponentAction {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Build', 'Test')]
        [String]$Action,

        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product,

        [String[]]$Component,

        [String]$WorkspaceRoot,

        [Parameter(Mandatory)]
        [Management.Automation.PSCmdlet]$Caller
    )

    $services = @($Product.Components.GetEnumerator() |
            Where-Object { $_.Value.Kind -eq 'service' } |
            Select-Object -ExpandProperty Key |
            Sort-Object)
    $targets = if ($Component) { $Component } else { $services }
    foreach ($name in $targets) {
        if ($name -notin $services) { throw "Component '$name' is not a service of product '$($Product.Name)'." }
        $definition = $Product.Components[$name]
        $directory = Resolve-ComponentDirectory -Product $Product -WorkspaceRoot $WorkspaceRoot -Component $name
        if (-not $Caller.ShouldProcess($directory, "$Action $name with the $($definition.Stack) provider")) { continue }

        $provider = Find-PltfExtension -Kind Provider -Name $definition.Stack
        $timer = [Diagnostics.Stopwatch]::StartNew()
        # Tool output is a log for the reader; the pipeline carries only the results.
        & "$($provider.Name)\Invoke-Provider$Action" -Component $definition -WorkingDirectory $directory | Out-Host
        [PSCustomObject]@{
            PSTypeName = 'PlatformTools.ComponentResult'
            Component  = $name
            Action     = $Action
            Duration   = $timer.Elapsed
        }
    }
}
