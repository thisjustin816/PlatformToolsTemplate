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

.PARAMETER AsJson
With -WhatIf, returns the plan as JSON.

.EXAMPLE
Start-PltfProduct -Product example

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
        return $plan
    }

    $provided = @{}
    $sessions = @{}
    $resources = [Collections.Generic.List[PSCustomObject]]::new()
    $services = [Collections.Generic.List[Collections.IDictionary]]::new()
    $stop = [Threading.CancellationTokenSource]::CreateLinkedTokenSource($CancellationToken)
    try {
        foreach ($step in $plan) {
            $context = @{ product = $definition.Name; environment = $step.Environment }
            if ($step.Mode -eq 'cloud') {
                $provided[$step.Component] = Resolve-CloudProvide -Product $definition -Step $step -Context $context -Sessions $sessions
                Write-Information -MessageData "Using $($step.Component) from $($step.Environment) through $($step.Using)." -InformationAction Continue
                continue
            }

            if ($step.Kind -eq 'resource') {
                $extension = Find-PltfExtension -Kind Local -Name $step.Using
                $resources.Add([PSCustomObject]@{ Module = $extension.Name; Component = $step.Component })
                $provided[$step.Component] = & "$($extension.Name)\Start-LocalResource" `
                    -Product $definition.Name -Component $step.Component -Binding $step.Binding
                Write-Information -MessageData "Started $($step.Component) through $($step.Using)." -InformationAction Continue
                continue
            }

            $inputs = @{}
            foreach ($dependency in $step.DependsOn) {
                foreach ($entry in $provided[$dependency].GetEnumerator()) { $inputs[$entry.Key] = $entry.Value }
            }
            foreach ($entry in (Expand-PltfText -InputObject ($step.Binding.Environment ?? @{}) -Values $context).GetEnumerator()) {
                $inputs[$entry.Key] = $entry.Value
            }
            $provider = Find-PltfExtension -Kind Provider -Name $step.Using
            $directory = Resolve-ComponentDirectory -Product $definition -WorkspaceRoot $WorkspaceRoot -Component $step.Component
            $command = & "$($provider.Name)\Get-ProviderRunCommand" `
                -Component $definition.Components[$step.Component] -Binding $step.Binding -WorkingDirectory $directory
            $job = Start-ThreadJob -Name $step.Component -ScriptBlock {
                param($FilePath, $ArgumentList, $Directory, $Environment, $Token)
                Import-Module -Name JBUtils -MinimumVersion 1.12.1 -ErrorAction Stop
                Invoke-NativeCommand -FilePath $FilePath -ArgumentList $ArgumentList -WorkingDirectory $Directory `
                    -ExactEnvironment $Environment -CancellationToken $Token -FailureMessage "'$FilePath' stopped."
            } -ArgumentList @(
                $command.FilePath, $command.ArgumentList, $command.WorkingDirectory
                (New-PltfEnvironment -Values $inputs -PassThrough $definition.PassThrough), $stop.Token
            )
            $service = @{ Name = $step.Component; Job = $job; Buffer = [Text.StringBuilder]::new() }
            $services.Add($service)
            if ($step.Binding.Port) {
                Wait-ServicePort -Service $service -Port $step.Binding.Port -CancellationToken $stop.Token
                $context.port = $step.Binding.Port
            }
            $provided[$step.Component] = Expand-PltfText -InputObject ($step.Binding.Provides ?? @{}) -Values $context
            Write-Information -MessageData "Started $($step.Component) through $($step.Using)." -InformationAction Continue
        }

        Write-Information -MessageData 'Running. Press Ctrl-C to stop.' -InformationAction Continue
        while (-not $stop.IsCancellationRequested) {
            foreach ($service in $services) {
                Write-ServiceOutput -Service $service
                if ($service.Job.State -in @('Completed', 'Failed', 'Stopped')) {
                    throw "Service '$($service.Name)' exited, so the run is stopping."
                }
            }
            Start-Sleep -Milliseconds 200
        }
    }
    finally {
        $stop.Cancel()
        foreach ($service in $services) {
            $null = Wait-Job -Job $service.Job -Timeout 15
            Write-ServiceOutput -Service $service -Flush
            Remove-Job -Job $service.Job -Force
        }
        if (-not $KeepResources) {
            for ($index = $resources.Count - 1; $index -ge 0; $index--) {
                $resource = $resources[$index]
                try {
                    & "$($resource.Module)\Stop-LocalResource" -Product $definition.Name -Component $resource.Component -Confirm:$false
                }
                catch {
                    $failure = $_
                    Write-Warning -Message "Could not stop $($resource.Component): $($failure.Exception.Message)"
                }
            }
        }
        $stop.Dispose()
    }
}
