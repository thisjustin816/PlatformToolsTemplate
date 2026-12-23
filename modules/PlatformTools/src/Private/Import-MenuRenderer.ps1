<#
.SYNOPSIS
Loads PwshSpectreConsole, which draws the menu.

.DESCRIPTION
Only the menu needs it, so it is loaded here rather than with the module, which scripts, agents and
background runs also use.
#>
function Import-MenuRenderer {
    [CmdletBinding()]
    [OutputType([Void])]
    param()

    $module = @{ Name = 'PwshSpectreConsole'; MinimumVersion = '2.6.3'; MaximumVersion = '2.999.999' }
    try { Import-Module @module -ErrorAction Stop }
    catch {
        throw 'The menu needs PwshSpectreConsole 2.6.3 or a later 2.x version. Run ./build.ps1, which installs ' +
        "it, or run: Install-PSResource -Name PwshSpectreConsole -Version '[2.6.3,3.0)'. $($_.Exception.Message)"
    }
}
