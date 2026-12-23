<#
.SYNOPSIS
Works through a run plan, then streams service output until the run is cancelled or a service exits.

.DESCRIPTION
Stops the services and removes the local resources it started before it returns. A background run
passes Record, whose service states are kept current, and LogDirectory, which receives run.log and one
log per service.
#>
function Invoke-ProductRun {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product,

        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.RunStep')]
        [Object[]]$Plan,

        [String]$WorkspaceRoot,

        [Threading.CancellationToken]$CancellationToken = [Threading.CancellationToken]::None,

        [Switch]$KeepResources,

        [Collections.IDictionary]$Record,

        [String]$LogDirectory
    )

    $runLog = $LogDirectory ? (Join-Path $LogDirectory 'run.log') : ''
    $provided = @{}
    $sessions = @{}
    $resources = [Collections.Generic.List[PSCustomObject]]::new()
    $services = [Collections.Generic.List[Collections.IDictionary]]::new()
    $stop = [Threading.CancellationTokenSource]::CreateLinkedTokenSource($CancellationToken)
    try {
        foreach ($step in $Plan) {
            $context = @{ product = $Product.Name; environment = $step.Environment }
            if ($step.Mode -eq 'cloud') {
                $provided[$step.Component] = Resolve-CloudProvide `
                    -Product $Product -Step $step -Context $context -Sessions $sessions
                $message = "Using $($step.Component) from $($step.Environment) through $($step.Using)."
                Write-RunMessage $message -LogPath $runLog
                continue
            }

            if ($step.Kind -eq 'resource') {
                $extension = Find-PltfExtension -Kind Local -Name $step.Using
                $resources.Add([PSCustomObject]@{ Module = $extension.Name; Component = $step.Component })
                $provided[$step.Component] = & "$($extension.Name)\Start-LocalResource" `
                    -Product $Product.Name -Component $step.Component -Binding $step.Binding
                Write-RunMessage "Started $($step.Component) through $($step.Using)." -LogPath $runLog
                continue
            }

            $inputs = @{}
            foreach ($dependency in $step.DependsOn) {
                foreach ($entry in $provided[$dependency].GetEnumerator()) { $inputs[$entry.Key] = $entry.Value }
            }
            $bindingEnvironment = Expand-PltfText -InputObject ($step.Binding.Environment ?? @{}) -Values $context
            foreach ($entry in $bindingEnvironment.GetEnumerator()) {
                $inputs[$entry.Key] = $entry.Value
            }
            $provider = Find-PltfExtension -Kind Provider -Name $step.Using
            $directory = Resolve-ComponentDirectory `
                -Product $Product -WorkspaceRoot $WorkspaceRoot -Component $step.Component
            $command = & "$($provider.Name)\Get-ProviderRunCommand" `
                -Component $Product.Components[$step.Component] -Binding $step.Binding -WorkingDirectory $directory
            $service = Start-CommandJob `
                -Name $step.Component `
                -Command $command `
                -Environment (New-PltfEnvironment -Values $inputs -PassThrough $Product.PassThrough) `
                -CancellationToken $stop.Token `
                -LogPath ($LogDirectory ? (Join-Path $LogDirectory "$($step.Component).log") : '')
            $services.Add($service)
            if ($step.Binding.Port) {
                Wait-ServicePort -Service $service -Port $step.Binding.Port -CancellationToken $stop.Token
                $context.port = $step.Binding.Port
            }
            $provided[$step.Component] = Expand-PltfText -InputObject ($step.Binding.Provides ?? @{}) -Values $context
            Set-ServiceState -Record $Record -Component $step.Component -State 'running'
            Write-RunMessage "Started $($step.Component) through $($step.Using)." -LogPath $runLog
        }

        if ($Record) {
            $Record.State = 'running'
            Save-RunRecord -Record $Record
        }
        Write-RunMessage ($Record ? 'Running.' : 'Running. Press Ctrl-C to stop.') -LogPath $runLog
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
                    & "$($resource.Module)\Stop-LocalResource" `
                        -Product $Product.Name -Component $resource.Component -Confirm:$false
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
