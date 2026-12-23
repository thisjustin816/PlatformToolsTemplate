<#
.SYNOPSIS
Switches the terminal to the menu's own screen and takes over Ctrl-C.
#>
function Open-MenuScreen {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Screen
    )

    $Screen.CtrlC = [Console]::TreatControlCAsInput
    $Screen.Encoding = [Console]::OutputEncoding
    [Console]::TreatControlCAsInput = $true
    # A Windows console can start in a code page without the box characters.
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    & $Screen.Write "`e[?1049h`e[?25l"
    $Screen.IsOpen = $true
}
