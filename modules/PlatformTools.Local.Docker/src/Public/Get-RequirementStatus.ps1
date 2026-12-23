<#
.SYNOPSIS
Reports whether Docker is installed and its engine is running.

.DESCRIPTION
Asks the engine for its version and changes nothing.

.PARAMETER Definition
The local docker bindings of the product.

.EXAMPLE
Get-RequirementStatus -Definition $definition
#>
function Get-RequirementStatus {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', 'Definition',
        Justification = 'Every extension takes its definitions; Docker is needed whatever they hold.'
    )]
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Collections.IDictionary[]]$Definition = @()
    )

    $message = if (-not (Get-Command -Name 'docker' -CommandType Application -ErrorAction Ignore)) {
        'Install Docker.'
    }
    else {
        try { $null = Invoke-Docker -ArgumentList @('version', '--format', '{{.Server.Version}}') }
        catch { 'Start Docker. Its engine does not answer.' }
    }
    [PSCustomObject]@{
        PSTypeName = 'PlatformTools.Requirement'
        Name       = 'docker'
        State      = $message ? 'Missing' : 'Ready'
        Message    = "$message"
    }
}
