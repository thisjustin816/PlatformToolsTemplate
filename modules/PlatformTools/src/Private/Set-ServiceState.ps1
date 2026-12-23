<#
.SYNOPSIS
Records a service's state in a background run's record.
#>
function Set-ServiceState {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Updates the run record of a run the caller confirmed.'
    )]
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Collections.IDictionary]$Record,

        [Parameter(Mandatory)]
        [String]$Component,

        [Parameter(Mandatory)]
        [String]$State
    )

    if (-not $Record) { return }
    foreach ($service in $Record.Services | Where-Object { $_.Component -eq $Component }) { $service.State = $State }
    Save-RunRecord -Record $Record
}
