<#
.SYNOPSIS
Returns the terminal text that turns the previous frame into the next one.

.DESCRIPTION
Moves to each row that differs and rewrites only that row, so nothing scrolls and unchanged rows do not
flicker. Returns an empty string when the frames are the same. The whole update is wrapped in the
synchronized output mode, which terminals that support it show in one step and others ignore.
#>
function Get-FrameUpdate {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [String[]]$Previous = @(),

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [String[]]$Next,

        [Switch]$Clear
    )

    $old = $Clear ? @() : $Previous
    $changes = [Text.StringBuilder]::new()
    if ($Clear) { $null = $changes.Append("`e[2J") }
    for ($index = 0; $index -lt [Math]::Max($old.Count, $Next.Count); $index++) {
        $line = $index -lt $Next.Count ? $Next[$index] : ''
        if ($index -lt $old.Count -and $old[$index] -ceq $line) { continue }
        # The line is cleared after it is written, so it is never blank in between.
        $null = $changes.Append("`e[$($index + 1);1H$line`e[K")
    }
    $changes.Length ? "`e[?2026h$changes`e[?2026l" : ''
}
