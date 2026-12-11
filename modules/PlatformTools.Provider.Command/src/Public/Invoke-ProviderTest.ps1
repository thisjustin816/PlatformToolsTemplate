<#
.SYNOPSIS
Runs the component's Test command in its directory.

.PARAMETER Component
Component definition from the product configuration.

.PARAMETER WorkingDirectory
Directory the component tests in.

.EXAMPLE
Invoke-ProviderTest -Component @{ Test = @('npm', 'test') } -WorkingDirectory ./orders
#>
function Invoke-ProviderTest {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Component,

        [Parameter(Mandatory)]
        [String]$WorkingDirectory
    )

    Invoke-DeclaredCommand -Purpose 'test' -Command $Component.Test -WorkingDirectory $WorkingDirectory
}
