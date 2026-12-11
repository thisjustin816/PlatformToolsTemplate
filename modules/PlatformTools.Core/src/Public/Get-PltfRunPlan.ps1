<#
.SYNOPSIS
Chooses a binding for each component and orders the components for a run.

.DESCRIPTION
Selects the requested components and everything they depend on. Each component runs in the mode its
name is given in Local or Cloud, otherwise the mode the profile lists it under, otherwise the profile's
Default. A component with a single binding always uses it unless Local or Cloud asks otherwise.
The plan holds configuration and references only, never resolved values.

.PARAMETER Product
Product returned by Get-PltfProduct.

.PARAMETER ProfileName
Profile from the product configuration. The local profile, with every component local, exists
even when the configuration does not define it.

.PARAMETER Component
Components to run. Defaults to every component.

.PARAMETER Local
Components to run locally regardless of the profile.

.PARAMETER Cloud
Components to use from the cloud regardless of the profile.

.PARAMETER Environment
Cloud environment for cloud bindings. Defaults to the profile's Environment.

.EXAMPLE
Get-PltfProduct -Name example | Get-PltfRunPlan -ProfileName hybrid -Local orders
#>
function Get-PltfRunPlan {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory, ValueFromPipeline)]
        [PSTypeName('PlatformTools.Product')]
        $Product,

        [Alias('Profile')]
        [String]$ProfileName = 'local',

        [String[]]$Component,

        [String[]]$Local = @(),

        [String[]]$Cloud = @(),

        [String]$Environment
    )

    process {
        $runProfile = $Product.Profiles[$ProfileName]
        if (-not $runProfile) {
            if ($ProfileName -ne 'local') { throw "Product '$($Product.Name)' has no profile '$ProfileName'." }
            $runProfile = @{ Default = 'local' }
        }
        foreach ($componentName in $Local + $Cloud) {
            if (-not $Product.Components.Contains($componentName)) {
                throw "Component '$componentName' is not defined."
            }
        }
        $conflict = @($Local | Where-Object { $_ -in $Cloud })
        if ($conflict) { throw "Components cannot be both local and cloud: $($conflict -join ', ')." }
        if (-not $Environment) { $Environment = $runProfile.Environment }

        $targets = if ($Component) { $Component } else { @($Product.Components.Keys) }
        foreach ($componentName in @(Get-ComponentOrder -Components $Product.Components -Name $targets)) {
            $definition = $Product.Components[$componentName]
            $requested = if ($componentName -in $Local) { 'local' }
            elseif ($componentName -in $Cloud) { 'cloud' }
            $mode = if ($requested) { $requested }
            elseif ($definition.Bindings.Count -eq 1) { @($definition.Bindings.Keys)[0] }
            elseif ($componentName -in @($runProfile.Local)) { 'local' }
            elseif ($componentName -in @($runProfile.Cloud)) { 'cloud' }
            else { $runProfile.Default }

            $binding = $definition.Bindings[$mode]
            if (-not $binding) { throw "Component '$componentName' has no $mode binding." }
            if ($mode -eq 'cloud' -and -not $Environment) {
                throw "Component '$componentName' is bound to the cloud, so the run needs an Environment."
            }

            [PSCustomObject]@{
                PSTypeName  = 'PlatformTools.RunStep'
                Component   = $componentName
                Kind        = $definition.Kind
                Mode        = $mode
                Using       = if ($binding.Using) { $binding.Using } else { $definition.Stack }
                Environment = if ($mode -eq 'cloud') { $Environment } else { $null }
                DependsOn   = @($definition.DependsOn | Where-Object { $_ })
                Binding     = $binding
            }
        }
    }
}
