<#
.SYNOPSIS
Returns a screen for the menu, or nothing when this terminal cannot redraw in place.

.DESCRIPTION
The terminal functions are held in the screen so tests can supply their own. Callers without a screen
fall back to numbered prompts.
#>
function New-MenuScreen {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Returns a new object; Open-MenuScreen changes the terminal.'
    )]
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param()

    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) { return }
    if (-not $Host.UI.SupportsVirtualTerminal -or $env:TERM -eq 'dumb') { return }
    @{
        Write   = { param($Text) [Console]::Write($Text) }
        ReadKey = { if ([Console]::KeyAvailable) { [Console]::ReadKey($true) } }
        GetSize = { $Host.UI.RawUI.WindowSize }
        Frame   = @()
        Width   = 0
        Height  = 0
        Quit    = $false
    }
}
