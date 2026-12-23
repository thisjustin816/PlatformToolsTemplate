<#
.SYNOPSIS
Starts a detached host for a run and waits until its services are running.

.DESCRIPTION
The host is a PowerShell process that outlives this terminal. It works from the request in the run
record and resolves cloud values itself, so none of them are written to disk or passed to it.
#>
function Start-BackgroundRun {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Start-PltfProduct confirms the run.'
    )]
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [Parameter(Mandatory)]
        [Object[]]$Plan,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Request
    )

    $directory = Get-StateDirectory -Product $Product
    $recordPath = Join-Path $directory 'run.json'
    Remove-Item -LiteralPath $recordPath, (Join-Path $directory 'logs') -Recurse -Force -ErrorAction Ignore
    # Without -Force this fails when another start got here first, so only one host can be launched.
    $null = New-Item -ItemType File -Path $recordPath -ErrorAction Stop
    $record = @{
        Product  = $Product
        State    = 'starting'
        Created  = [DateTime]::UtcNow.Ticks
        Request  = $Request
        Services = @(
            foreach ($step in $Plan | Where-Object { $_.Kind -eq 'service' -and $_.Mode -eq 'local' }) {
                @{ Component = $step.Component; Using = $step.Using; Port = $step.Binding.Port; State = 'starting' }
            }
        )
    }
    Save-RunRecord -Record $record

    $module = $ExecutionContext.SessionState.Module
    $manifest = (Join-Path $module.ModuleBase "$($module.Name).psd1") -replace "'", "''"
    $command = "& (Import-Module -Name '$manifest' -PassThru) { Invoke-BackgroundRun -Product '$Product' }"
    try {
        $child = Start-DetachedProcess `
            -FilePath ([Environment]::ProcessPath) `
            -ArgumentList @('-NoProfile', '-NonInteractive', '-Command', $command) `
            -WorkingDirectory $directory `
            -Confirm:$false
    }
    catch {
        $failure = $_
        Remove-Item -LiteralPath $recordPath -Force
        $reason = $failure.Exception.GetBaseException()
        # Windows denies access when the terminal belongs to a job that its processes cannot leave.
        if ($IsWindows -and $reason -is [ComponentModel.Win32Exception] -and $reason.NativeErrorCode -eq 5) {
            throw 'This terminal stops everything it started when it closes. Use another terminal, or start ' +
            'the product without -Background.'
        }
        throw
    }

    while ($record.State -eq 'starting') {
        Start-Sleep -Milliseconds 200
        $isAlive = Get-Process -Id $child.Id -ErrorAction Ignore
        $record = Get-RunRecord -Product $Product
        if (-not $record) { throw "The background run of '$Product' was stopped while it was starting." }
        if (-not $isAlive -and $record.State -eq 'starting') {
            $record.State = 'failed'
            $record.Error = 'The background host exited before it could start the run.'
            Save-RunRecord -Record $record
        }
    }
    if ($record.State -ne 'running') {
        throw "The background run of '$Product' did not start. $($record.Error) See Get-PltfLog -Product $Product."
    }
}
