<#
.SYNOPSIS
Shows a run progress message on the information stream, which callers can redirect or silence.

.DESCRIPTION
With LogPath it also appends the message to that file.
#>
function Write-RunMessage {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [String]$Message,

        [String]$LogPath
    )

    Write-Information -MessageData $Message -InformationAction Continue
    if ($LogPath) { Add-Content -LiteralPath $LogPath -Value $Message -Encoding utf8NoBOM }
}
