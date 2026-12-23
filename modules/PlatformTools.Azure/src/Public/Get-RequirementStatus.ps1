<#
.SYNOPSIS
Reports whether the Azure CLI is installed.

.DESCRIPTION
Does not check for a session, which depends on the environment a run uses.

.PARAMETER Definition
The product's azure settings.

.EXAMPLE
Get-RequirementStatus -Definition $definition
#>
function Get-RequirementStatus {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', 'Definition',
        Justification = 'Every extension takes its definitions; the CLI is needed whatever they hold.'
    )]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Collections.IDictionary[]]$Definition = @()
    )

    $isPresent = [Boolean](Get-Command -Name 'az' -CommandType Application -ErrorAction Ignore)
    [PSCustomObject]@{
        PSTypeName = 'PlatformTools.Requirement'
        Name       = 'az'
        State      = $isPresent ? 'Ready' : 'Missing'
        Message    = $isPresent ? '' : 'Install the Azure CLI to use cloud bindings.'
    }
}
