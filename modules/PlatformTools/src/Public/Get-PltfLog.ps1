<#
.SYNOPSIS
Shows the log of a product's latest background run.

.DESCRIPTION
Returns the end of a service's log, or of the run's own log, which records what started and why a run
failed. Logs are kept until the next background run starts.

.PARAMETER Product
Product name.

.PARAMETER Component
Service whose log to show. Without it, shows the run's own log.

.PARAMETER Tail
Number of lines to return from the end of the log.

.PARAMETER Follow
Keeps returning new lines until Ctrl-C.

.EXAMPLE
Get-PltfLog -Product example -Component orders -Follow
#>
function Get-PltfLog {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
        [String]$Product,

        [String]$Component = 'run',

        [ValidateRange(1, [Int32]::MaxValue)]
        [Int32]$Tail = 100,

        [Switch]$Follow
    )

    $directory = Join-Path (Get-StateDirectory -Product $Product) 'logs'
    $logs = @(Get-ChildItem -LiteralPath $directory -Filter '*.log' -File -ErrorAction Ignore)
    $log = $logs | Where-Object BaseName -EQ $Component
    if (-not $log) {
        $available = $logs ? "Logs exist for: $($logs.BaseName -join ', ')." : 'It has had no background run.'
        throw "Product '$Product' has no log for '$Component'. $available"
    }
    Get-Content -LiteralPath $log.FullName -Tail $Tail -Wait:$Follow
}
