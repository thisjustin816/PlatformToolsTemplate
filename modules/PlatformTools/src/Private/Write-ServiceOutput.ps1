<#
.SYNOPSIS
Writes a running service's new output as lines prefixed with its name.

.DESCRIPTION
A service with a LogPath also gets each line, without the prefix, appended to that file. Flush
includes an unfinished last line.
#>
function Write-ServiceOutput {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Service,

        [Switch]$Flush
    )

    $lines = @(Receive-ServiceLine -Service $Service -Flush:$Flush)
    if (-not $lines) { return }
    foreach ($line in $lines) {
        Write-Information -MessageData "[$($Service.Name)] $line" -InformationAction Continue
    }
    if ($Service.LogPath) { Add-Content -LiteralPath $Service.LogPath -Value $lines -Encoding utf8NoBOM }
}
