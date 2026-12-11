<#
.SYNOPSIS
Shows a run progress message on the information stream, which callers can redirect or silence.
#>
function Write-RunMessage {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [String]$Message
    )

    Write-Information -MessageData $Message -InformationAction Continue
}
