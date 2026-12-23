<#
.SYNOPSIS
Returns the complete lines a running command has written since the last call.

.DESCRIPTION
Output arrives in chunks that can split a line, so a partial line waits in the service's buffer
until it is complete. Flush returns whatever remains.
#>
function Receive-ServiceLine {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Service,

        [Switch]$Flush
    )

    $jobErrors = $null
    $chunks = Receive-Job -Job $Service.Job -ErrorVariable jobErrors -ErrorAction SilentlyContinue
    foreach ($chunk in $chunks) { $null = $Service.Buffer.Append([String]$chunk) }

    $text = $Service.Buffer.ToString()
    $end = $text.LastIndexOf("`n")
    $complete = if ($Flush) { $text } elseif ($end -ge 0) { $text.Substring(0, $end + 1) } else { '' }
    $null = $Service.Buffer.Remove(0, $complete.Length)

    foreach ($line in $complete -split '\r?\n') { if ($line) { $line } }
    foreach ($failure in $jobErrors) { [String]$failure }
}
