<#
.SYNOPSIS
Runs the Docker CLI and returns its output lines.

.DESCRIPTION
Environment holds values that `docker run -e NAME` reads from the CLI's own environment, so they
never appear in the command line.
#>
function Invoke-Docker {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [String[]]$ArgumentList,

        [Collections.IDictionary]$Environment,

        [String]$FailureMessage = 'Docker failed.'
    )

    $invoke = @{ FilePath = 'docker'; ArgumentList = $ArgumentList; FailureMessage = $FailureMessage }
    if ($Environment -and $Environment.Count) { $invoke.Environment = $Environment }
    Invoke-NativeCommand @invoke | ForEach-Object { [String]$_ }
}
