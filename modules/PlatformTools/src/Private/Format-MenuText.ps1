<#
.SYNOPSIS
Makes text safe for one row of the screen: no control characters, and cut to a width.

.DESCRIPTION
Text that does not fit ends in an ellipsis. Width counts terminal cells, because some characters, such
as Chinese ones and emoji, fill two. Pad fills the rest of the width with spaces.
#>
function Format-MenuText {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [AllowEmptyString()]
        [AllowNull()]
        [String]$Text,

        [Parameter(Mandatory)]
        [Int32]$Width,

        [String]$Style,

        [Switch]$Pad
    )

    if ($Width -le 0) { return '' }
    $escapeSequence = '\x1b(\[[0-?]*[ -/]*[@-~]|\][^\x07\x1b]*(\x07|\x1b\\)?|.)?'
    $clean = $Text -replace $escapeSequence -replace '\t', '    ' -replace '\p{Cc}'
    $cells = $clean.Length
    if ($clean -match '[^\x20-\x7e]') {
        $cells = 0
        $result = [Text.StringBuilder]::new()
        $lastFit = 0
        foreach ($rune in $clean.EnumerateRunes()) {
            $value = $rune.ToString()
            $isMark = [Text.Rune]::GetUnicodeCategory($rune) -in @('NonSpacingMark', 'EnclosingMark', 'Format')
            # RawUI knows the wide characters of the basic plane; those beyond it are nearly all wide.
            $size = if ($isMark) { 0 } elseif ($value.Length -gt 1) { 2 }
            else { $Host.UI.RawUI.LengthInBufferCells($value) }
            $cells += $size
            if ($cells -le $Width) { $null = $result.Append($value) }
            if ($cells -le $Width - 1) { $lastFit = $result.Length }
        }
        if ($cells -gt $Width) {
            $clean = $result.ToString(0, $lastFit)
            $cells = $Width - 1
            $isCut = $true
        }
    }
    elseif ($cells -gt $Width) {
        $clean = $clean.Substring(0, $Width - 1)
        $isCut = $true
    }
    if ($isCut) {
        $clean += [Char]0x2026
        $cells = $Width
    }
    if ($Pad) { $clean += ' ' * [Math]::Max(0, $Width - $cells) }
    $Style ? ($Style + $clean + $PSStyle.Reset) : $clean
}
