<#
.SYNOPSIS
Returns the Spectre Console style of each part of the menu.

.DESCRIPTION
PrimaryColor and SecondaryColor come from PrivateData.PlatformToolsMenu in this module's manifest.
Without them the menu uses PwshSpectreConsole's own defaults, blue and grey. The colors of states keep
their usual meaning.
#>
function Get-MenuStyle {
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param()

    $settings = $ExecutionContext.SessionState.Module.PrivateData.PlatformToolsMenu
    $primary = $settings.PrimaryColor ? $settings.PrimaryColor : 'blue'
    $secondary = $settings.SecondaryColor ? $settings.SecondaryColor : 'grey'
    @{
        Border   = $primary
        Title    = "bold $primary"
        Selected = "bold $primary"
        Muted    = $secondary
        Good     = 'green'
        Busy     = 'yellow'
        Bad      = 'red'
    }
}
