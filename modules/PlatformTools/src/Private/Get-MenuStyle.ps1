<#
.SYNOPSIS
Returns the escape sequences for the menu's text styles.

.DESCRIPTION
Uses the terminal's own palette, so the menu follows its light or dark theme. Returns nothing for
every style when NO_COLOR is set.
#>
function Get-MenuStyle {
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param()

    if ($env:NO_COLOR) { return @{} }
    @{
        Border   = $PSStyle.Foreground.Blue
        Title    = $PSStyle.Bold + $PSStyle.Foreground.Cyan
        Selected = $PSStyle.Bold + $PSStyle.Foreground.Cyan
        Muted    = $PSStyle.Foreground.BrightBlack
        Good     = $PSStyle.Foreground.Green
        Busy     = $PSStyle.Foreground.Yellow
        Bad      = $PSStyle.Foreground.Red
    }
}
