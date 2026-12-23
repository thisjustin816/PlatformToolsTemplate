<#
.SYNOPSIS
Gives the terminal back as it was before Open-MenuScreen.
#>
function Close-MenuScreen {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Collections.IDictionary]$Screen
    )

    if (-not $Screen.IsOpen) { return }
    & $Screen.Write "`e[0m`e[?25h`e[?1049l"
    [Console]::TreatControlCAsInput = $Screen.CtrlC
    [Console]::OutputEncoding = $Screen.Encoding
    $Screen.IsOpen = $false
}
