<#
.SYNOPSIS
Waits briefly for a key and returns its name or character, or nothing.

.DESCRIPTION
Ctrl-C arrives as CtrlC, because the menu has to stop a running command and restore the terminal itself.
#>
function Read-MenuKey {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Screen
    )

    $key = & $Screen.ReadKey
    if (-not $key) {
        Start-Sleep -Milliseconds 40
        return
    }
    if ($key.Key -eq [ConsoleKey]::C -and $key.Modifiers -band [ConsoleModifiers]::Control) { return 'CtrlC' }
    if ([Char]::IsControl($key.KeyChar) -or $key.KeyChar -eq [Char]0) { return [String]$key.Key }
    [String]$key.KeyChar
}
