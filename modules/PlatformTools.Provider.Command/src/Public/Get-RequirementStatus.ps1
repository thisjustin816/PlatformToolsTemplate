<#
.SYNOPSIS
Reports whether the programs that the components run are installed.

.DESCRIPTION
Looks up the first item of each Build, Test and Run command. A program given as a path is left out,
because it is relative to the component.

.PARAMETER Definition
The components that use this stack.

.EXAMPLE
Get-RequirementStatus -Definition $definition
#>
function Get-RequirementStatus {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Collections.IDictionary[]]$Definition = @()
    )

    $programs = foreach ($component in $Definition) {
        foreach ($command in $component.Build, $component.Test, $component.Bindings.local.Run) {
            if ($command) { [String]@($command)[0] }
        }
    }
    foreach ($program in $programs | Where-Object { $_ -notmatch '[\\/]' } | Sort-Object -Unique) {
        $isPresent = [Boolean](Get-Command -Name $program -CommandType Application -ErrorAction Ignore)
        [PSCustomObject]@{
            PSTypeName = 'PlatformTools.Requirement'
            Name       = $program
            State      = $isPresent ? 'Ready' : 'Missing'
            Message    = $isPresent ? '' : "Install $program and make sure it is on PATH."
        }
    }
}
