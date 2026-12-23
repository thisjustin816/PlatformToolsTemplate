<#
.SYNOPSIS
Adds a menu task's new output to its log and sets its Result once it has ended.
#>
function Update-MenuTask {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Collects the output of a task the user started.'
    )]
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Task
    )

    # Read the state first, so output written just before the end is still collected below.
    $state = $Task.Job.State
    $isDone = $state -in @('Completed', 'Failed', 'Stopped')
    $lines = @(Receive-ServiceLine -Service $Task -Flush:$isDone)
    if ($lines) { Add-Content -LiteralPath $Task.LogPath -Value $lines -Encoding utf8NoBOM }
    if (-not $isDone) { return }
    $Task.Result = if ($Task.Cancellation.IsCancellationRequested) { 'stopped' }
    else { $state -eq 'Completed' ? 'succeeded' : 'failed' }
    Remove-Job -Job $Task.Job -Force
    $Task.Cancellation.Dispose()
}
