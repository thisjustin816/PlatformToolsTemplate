<#
.SYNOPSIS
Returns text as a Spectre Console element that takes exactly one row.

.DESCRIPTION
Spectre Console wraps text that does not fit, which would push the rest of the menu down. Text is cut
here instead, and ends in an ellipsis. Color sequences and control characters in it are left out, because
log lines can hold them.
#>
function New-MenuLine {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Returns a new object and changes nothing.'
    )]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseOutputTypeCorrectly', '',
        Justification = 'The type is not loaded until the menu opens, so it cannot be declared.'
    )]
    [CmdletBinding()]
    param(
        [AllowEmptyString()]
        [AllowNull()]
        [String]$Text,

        [Parameter(Mandatory)]
        [Int32]$Width,

        [String]$Style
    )

    $escapeSequence = '\x1b(\[[0-?]*[ -/]*[@-~]|\][^\x07\x1b]*(\x07|\x1b\\)?|.)?'
    $clean = $Text -replace $escapeSequence -replace '\t', '    ' -replace '\p{Cc}'
    # Spectre Console leaves out a row without text.
    if (-not $clean) { $clean = ' ' }
    else {
        $segment = [Spectre.Console.Rendering.Segment]::new($clean)
        $parts = [Spectre.Console.Rendering.Segment]::SplitOverflow($segment, 'Ellipsis', [Math]::Max(1, $Width))
        $clean = $parts[0].Text
    }
    [Spectre.Console.Text]::new($clean, [Spectre.Console.Style]::Parse($Style ? $Style : 'default'))
}
