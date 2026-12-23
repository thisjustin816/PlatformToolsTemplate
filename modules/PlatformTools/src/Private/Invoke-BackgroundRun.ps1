<#
.SYNOPSIS
Runs a product inside the detached host, from the request in its run record.
#>
function Invoke-BackgroundRun {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Product
    )

    $record = Get-RunRecord -Product $Product
    $record.HostId = $PID
    $record.HostStarted = (Get-Process -Id $PID).StartTime.ToUniversalTime().Ticks
    Save-RunRecord -Record $record
    $logs = Join-Path (Get-StateDirectory -Product $Product) 'logs'
    $null = New-Item -ItemType Directory -Path $logs -Force

    try {
        $request = $record.Request
        $definition = Get-PltfProduct -Name $Product -ConfigRoot $request.ConfigRoot
        $planParameters = @{}
        foreach ($name in @('ProfileName', 'Local', 'Cloud', 'Component', 'Environment')) {
            if ($request[$name]) { $planParameters[$name] = $request[$name] }
        }
        Invoke-ProductRun `
            -Product $definition `
            -Plan @($definition | Get-PltfRunPlan @planParameters) `
            -WorkspaceRoot $request.WorkspaceRoot `
            -KeepResources:$request.KeepResources `
            -Record $record `
            -LogDirectory $logs
    }
    catch {
        $failure = $_
        $record.State = 'failed'
        $record.Error = $failure.Exception.Message
        Write-RunMessage "The run failed. $($record.Error)" -LogPath (Join-Path $logs 'run.log')
        Save-RunRecord -Record $record
    }
}
