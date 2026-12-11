<#
.SYNOPSIS
Resolves the values a cloud-bound component provides to the components that depend on it.

.DESCRIPTION
A Provides entry that is a string is used as is after placeholder expansion. A hashtable entry is a
reference that the cloud module resolves, such as a parameter or secret name. Each cloud session is
checked once per run and environment, recorded in Sessions.
#>
function Resolve-CloudProvide {
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product,

        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.RunStep')]
        $Step,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Context,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Sessions
    )

    $extension = Find-PltfExtension -Kind Cloud -Name $Step.Using
    $settings = Expand-PltfText -InputObject ($Product.Clouds[$Step.Using] ?? @{}) -Values $Context
    $sessionKey = "$($Step.Using)|$($Step.Environment)"
    if (-not $Sessions.Contains($sessionKey)) {
        & "$($extension.Name)\Assert-CloudSession" -Settings $settings
        $Sessions[$sessionKey] = $true
    }

    $values = @{}
    foreach ($entry in ($Step.Binding.Provides ?? @{}).GetEnumerator()) {
        $reference = Expand-PltfText -InputObject $entry.Value -Values $Context
        $values[$entry.Key] = if ($reference -is [String]) { $reference }
        else { & "$($extension.Name)\Resolve-CloudValue" -Reference $reference -Settings $settings }
    }
    $values
}
