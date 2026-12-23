<#
.SYNOPSIS
Lets the user pick one of a list of names and returns it, or nothing when they go back.
#>
function Select-MenuName {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Collections.IDictionary]$Screen,

        [Parameter(Mandatory)]
        [String]$Title,

        [Parameter(Mandatory)]
        [String[]]$Name,

        [String]$Selected
    )

    $view = @{ Title = $Title; Item = @($Name | ForEach-Object { @{ Label = $_; Value = $_ } }) }
    Select-MenuItem -Screen $Screen -Selected $Selected -GetView { $view }.GetNewClosure()
}
