<#
.SYNOPSIS
Asks a running menu task to stop. Update-MenuTask records when it has.
#>
function Stop-MenuTask {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'The user pressed Ctrl-C.'
    )]
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Task
    )

    # Without waiting, so the screen keeps showing the command's last output.
    $null = $Task.Cancellation.CancelAsync()
}
