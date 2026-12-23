<#
.SYNOPSIS
Runs a product with each component local or from the cloud, until stopped.

.DESCRIPTION
Plans the run with Get-PltfRunPlan, then works through it in dependency order. Cloud components are
resolved to their endpoints and secrets, local resources start through their local binding module,
and local services start through their stack provider with a complete environment: the operating
system variables, the product's PassThrough names, their binding's Environment and the values every
dependency provides. Resolved values stay in memory.

The command streams service output, prefixed with each service's name, until Ctrl-C, cancellation or
a service exit. It then stops the services and removes the local resources it started.

With -WhatIf it returns the plan without starting anything.

.PARAMETER Product
Product name.

.PARAMETER ProfileName
Profile that chooses local or cloud for each component. Defaults to local.

.PARAMETER Component
Components to run, with everything they depend on. Defaults to every component.

.PARAMETER Local
Components to run locally regardless of the profile.

.PARAMETER Cloud
Components to use from the cloud regardless of the profile.

.PARAMETER Environment
Cloud environment, such as dev. Defaults to the profile's Environment.

.PARAMETER WorkspaceRoot
Directory that holds the product's clones.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.PARAMETER CancellationToken
Stops the run when cancelled, for callers other than an interactive console.

.PARAMETER KeepResources
Leaves local resources running after the run for the next one. Stop-PltfProduct removes them.

.PARAMETER Background
Runs the product in a separate process that keeps running after this terminal closes. Returns the
status of its services once they have started. Use Get-PltfProductStatus, Get-PltfLog and
Stop-PltfProduct to follow and stop it.

.PARAMETER AsJson
With -WhatIf, returns the plan as JSON. With -Background, returns the status as JSON.

.EXAMPLE
Start-PltfProduct -Product example

.EXAMPLE
Start-PltfProduct -Product example -Background

.EXAMPLE
Start-PltfProduct -Product example -ProfileName hybrid -Local orders -WhatIf -AsJson
#>
function Start-PltfProduct {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([PSCustomObject], [String])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [Alias('Profile')]
        [String]$ProfileName = 'local',

        [String[]]$Component,

        [String[]]$Local = @(),

        [String[]]$Cloud = @(),

        [String]$Environment,

        [String]$WorkspaceRoot,

        [String]$ConfigRoot,

        [Threading.CancellationToken]$CancellationToken = [Threading.CancellationToken]::None,

        [Switch]$KeepResources,

        [Switch]$Background,

        [Switch]$AsJson
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    $planParameters = @{ ProfileName = $ProfileName; Local = $Local; Cloud = $Cloud }
    if ($Component) { $planParameters.Component = $Component }
    if ($Environment) { $planParameters.Environment = $Environment }
    $plan = @($definition | Get-PltfRunPlan @planParameters)
    $summary = ($plan | ForEach-Object { "$($_.Component) ($($_.Mode))" }) -join ', '
    if (-not $PSCmdlet.ShouldProcess($definition.Name, "Start $summary")) {
        if ($AsJson) { return ConvertTo-Json -InputObject $plan -Depth 10 }
        $plan | Write-Output
        return
    }

    $current = Get-RunRecord -Product $definition.Name
    if ($current.State -in @('starting', 'running')) {
        throw "'$($definition.Name)' is already running in the background. Stop it with Stop-PltfProduct first."
    }
    if ($Background) {
        $request = $planParameters + @{
            ConfigRoot    = $definition.ConfigRoot
            WorkspaceRoot = Resolve-ComponentDirectory -Product $definition -WorkspaceRoot $WorkspaceRoot
            KeepResources = [Boolean]$KeepResources
        }
        Start-BackgroundRun -Product $definition.Name -Plan $plan -Request $request
        return Get-PltfProductStatus -Product $definition.Name -ConfigRoot $definition.ConfigRoot -AsJson:$AsJson
    }
    Invoke-ProductRun `
        -Product $definition `
        -Plan $plan `
        -WorkspaceRoot $WorkspaceRoot `
        -CancellationToken $CancellationToken `
        -KeepResources:$KeepResources
}
