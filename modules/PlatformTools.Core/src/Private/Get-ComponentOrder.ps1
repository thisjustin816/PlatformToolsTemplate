<#
.SYNOPSIS
Orders components so each follows everything it depends on.

.DESCRIPTION
Includes the dependencies of the requested components. Components that are ready at the same time
are ordered by name, so a plan is stable between runs.
#>
function Get-ComponentOrder {
    [CmdletBinding()]
    [OutputType([String[]])]
    param(
        [Parameter(Mandatory)]
        [Collections.IDictionary]$Components,

        [Parameter(Mandatory)]
        [String[]]$Name
    )

    $selected = [Collections.Generic.HashSet[String]]::new([StringComparer]::Ordinal)
    $pending = [Collections.Generic.Queue[String]]::new()
    foreach ($componentName in $Name) {
        if (-not $Components.Contains($componentName)) { throw "Component '$componentName' is not defined." }
        $pending.Enqueue($componentName)
    }
    while ($pending.Count) {
        $componentName = $pending.Dequeue()
        if ($selected.Add($componentName)) {
            foreach ($dependency in @($Components[$componentName].DependsOn | Where-Object { $_ })) {
                $pending.Enqueue($dependency)
            }
        }
    }

    $ordered = [Collections.Generic.List[String]]::new()
    while ($ordered.Count -lt $selected.Count) {
        $ready = [Collections.Generic.List[String]]::new()
        foreach ($componentName in $selected | Sort-Object) {
            if ($componentName -in $ordered) { continue }
            $waiting = @($Components[$componentName].DependsOn | Where-Object { $_ -and $_ -notin $ordered })
            if (-not $waiting) { $ready.Add($componentName) }
        }
        if ($ready.Count -eq 0) {
            $remaining = @($selected | Where-Object { $_ -notin $ordered }) -join ', '
            throw "Components depend on each other in a cycle: $remaining."
        }
        $ordered.AddRange($ready)
    }
    $ordered.ToArray()
}
