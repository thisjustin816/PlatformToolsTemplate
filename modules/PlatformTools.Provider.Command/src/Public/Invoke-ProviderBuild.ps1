<#
.SYNOPSIS
Runs the component's Build command in its directory.

.PARAMETER Component
Component definition from the product configuration.

.PARAMETER WorkingDirectory
Directory the component builds in.

.EXAMPLE
Invoke-ProviderBuild -Component @{ Build = @('npm', 'run', 'build') } -WorkingDirectory ./orders
#>
function Invoke-ProviderBuild {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Component,

        [Parameter(Mandatory)]
        [String]$WorkingDirectory
    )

    Invoke-DeclaredCommand -Purpose 'build' -Command $Component.Build -WorkingDirectory $WorkingDirectory
}
