<#
.SYNOPSIS
Renders a Spectre Console element and returns its rows as terminal text.

.DESCRIPTION
Spectre Console's own live display writes every row again when one changes. With the rows in hand, the
menu can write only those that differ.
#>
function ConvertTo-MenuRow {
    [CmdletBinding()]
    [OutputType([String[]])]
    param(
        [Parameter(Mandatory)]
        $Renderable,

        [Parameter(Mandatory)]
        [Int32]$Width
    )

    $writer = [IO.StringWriter]::new()
    $settings = [Spectre.Console.AnsiConsoleSettings]::new()
    $settings.Ansi = 'Yes'
    $settings.Out = [Spectre.Console.AnsiConsoleOutput]::new($writer)
    # Without this, Spectre Console judges color support by the string writer and not by the terminal.
    if ($env:NO_COLOR) { $settings.ColorSystem = 'NoColors' }
    else { $settings.ColorSystem = [String][Spectre.Console.AnsiConsole]::Profile.Capabilities.ColorSystem }
    $console = [Spectre.Console.AnsiConsole]::Create($settings)
    $console.Profile.Width = $Width
    $console.Profile.Capabilities.Unicode = $true
    $console.Write($Renderable)
    $writer.ToString().TrimEnd("`r", "`n") -split '\r?\n'
}
