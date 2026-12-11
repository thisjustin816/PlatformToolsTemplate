<#
.SYNOPSIS
Writes a running service's new output as lines prefixed with its name.

.DESCRIPTION
Output arrives in chunks that can split a line, so a partial line waits in the service's buffer
until it is complete. Flush writes whatever remains.
#>
function Write-ServiceOutput {
    [CmdletBinding()]
    [OutputType([Void])]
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
    foreach ($line in $complete -split '\r?\n') {
        if ($line) { Write-Information -MessageData "[$($Service.Name)] $line" -InformationAction Continue }
    }
    foreach ($failure in $jobErrors) {
        Write-Information -MessageData "[$($Service.Name)] $failure" -InformationAction Continue
    }
}
