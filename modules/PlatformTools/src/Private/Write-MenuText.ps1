<#
.SYNOPSIS
Shows a line of the menu in a terminal that cannot redraw in place.
#>
function Write-MenuText {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [AllowEmptyString()]
        [String]$Text
    )

    Write-Information -MessageData $Text -InformationAction Continue
}
