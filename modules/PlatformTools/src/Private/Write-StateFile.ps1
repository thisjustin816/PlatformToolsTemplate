<#
.SYNOPSIS
Replaces a JSON state file in one step, so a reader never sees half of it.
#>
function Write-StateFile {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Path,

        [Parameter(Mandatory)]
        $Value
    )

    $temporary = "$Path.$PID.tmp"
    ConvertTo-Json -InputObject $Value -Depth 8 | Set-Content -LiteralPath $temporary -Encoding utf8NoBOM
    Move-Item -LiteralPath $temporary -Destination $Path -Force
}
