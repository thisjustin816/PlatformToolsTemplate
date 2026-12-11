<#
.SYNOPSIS
Returns the command that runs the component locally.

.DESCRIPTION
The orchestrator starts the returned command with the run's environment and stops it when the run
ends, so a provider only describes the command.

.PARAMETER Component
Component definition from the product configuration.

.PARAMETER Binding
The component's local binding, whose Run array holds the executable and its arguments.

.PARAMETER WorkingDirectory
Directory the component runs in.

.EXAMPLE
Get-ProviderRunCommand -Component $definition -Binding @{ Run = @('npm', 'start') } -WorkingDirectory ./orders
#>
function Get-ProviderRunCommand {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', 'Component',
        Justification = 'Every provider takes the component; this one needs only the binding.'
    )]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Component,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Binding,

        [Parameter(Mandatory)]
        [String]$WorkingDirectory
    )

    if (-not $Binding.Run) { throw 'The local binding declares no Run command.' }
    [PSCustomObject]@{
        FilePath         = [String]$Binding.Run[0]
        ArgumentList     = [String[]]@($Binding.Run | Select-Object -Skip 1 | ForEach-Object { [String]$_ })
        WorkingDirectory = $WorkingDirectory
    }
}
