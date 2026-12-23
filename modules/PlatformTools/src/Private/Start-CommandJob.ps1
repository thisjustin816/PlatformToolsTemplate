<#
.SYNOPSIS
Starts a command in a thread job and returns the job with a buffer for its output.

.DESCRIPTION
The command gets exactly the environment it is given. Cancelling the token stops the command and
every process it started.
#>
function Start-CommandJob {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Callers confirm the run or menu action that starts the command.'
    )]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', '',
        Justification = 'The thread job reads the parameters through $using:.'
    )]
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [String]$Name,

        [Parameter(Mandatory)]
        [PSCustomObject]$Command,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Environment,

        [Parameter(Mandatory)]
        [Threading.CancellationToken]$CancellationToken,

        [String]$LogPath
    )

    $job = Start-ThreadJob -Name $Name -ScriptBlock {
        Import-Module -Name JBUtils -MinimumVersion 1.15.0 -ErrorAction Stop
        $token = $using:CancellationToken
        $run = $using:Command
        try {
            Invoke-NativeCommand `
                -FilePath $run.FilePath `
                -ArgumentList $run.ArgumentList `
                -WorkingDirectory $run.WorkingDirectory `
                -ExactEnvironment $using:Environment `
                -CancellationToken $token `
                -FailureMessage "'$($run.FilePath)' stopped."
        }
        catch {
            # Cancellation is how a run is stopped, so only an exit before it is a failure.
            if (-not $token.IsCancellationRequested) { throw }
        }
    }
    @{ Name = $Name; Job = $job; Buffer = [Text.StringBuilder]::new(); LogPath = $LogPath }
}
