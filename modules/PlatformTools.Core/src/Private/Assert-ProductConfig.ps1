<#
.SYNOPSIS
Validates a product configuration and reports every problem at once.
#>
function Assert-ProductConfig {
    [CmdletBinding()]
    [OutputType([Void])]
    param(
        [Parameter(Mandatory)]
        [String]$Name,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Data
    )

    $problems = [Collections.Generic.List[String]]::new()
    $repositories = $Data.Repositories ?? @{}
    $components = $Data.Components
    if ($components -isnot [Collections.IDictionary] -or $components.Count -eq 0) {
        throw "Product '$Name' defines no components."
    }

    foreach ($repository in $repositories.GetEnumerator()) {
        $settings = $repository.Value
        if (-not ($settings.Url -xor $settings.Path)) {
            $problems.Add("Repository '$($repository.Key)' needs exactly one of Url or Path.")
        }
    }

    foreach ($entry in $components.GetEnumerator()) {
        $label = "Component '$($entry.Key)'"
        $component = $entry.Value
        if ($component.Kind -notin @('service', 'resource')) {
            $problems.Add("$label needs Kind 'service' or 'resource'.")
        }
        if ($component.Kind -eq 'service') {
            if (-not $component.Stack) { $problems.Add("$label needs a Stack.") }
            if (-not $repositories.Contains([String]$component.Repository)) {
                $problems.Add("$label names repository '$($component.Repository)', which is not defined.")
            }
        }
        foreach ($dependency in @($component.DependsOn)) {
            if ($dependency -and -not $components.Contains($dependency)) {
                $problems.Add("$label depends on '$dependency', which is not defined.")
            }
        }
        $bindings = $component.Bindings
        if ($bindings -isnot [Collections.IDictionary] -or $bindings.Count -eq 0) {
            $problems.Add("$label needs at least one binding.")
            continue
        }
        foreach ($binding in $bindings.GetEnumerator()) {
            if ($binding.Key -notin @('local', 'cloud')) {
                $problems.Add("$label has binding '$($binding.Key)'; bindings are 'local' or 'cloud'.")
            }
            $needsUsing = $binding.Key -eq 'cloud' -or $component.Kind -eq 'resource'
            if ($needsUsing -and -not $binding.Value.Using) {
                $problems.Add("$label needs Using in its $($binding.Key) binding.")
            }
            if ($binding.Key -eq 'local' -and $component.Kind -eq 'service' -and -not $binding.Value.Run) {
                $problems.Add("$label needs Run in its local binding.")
            }
        }
    }

    foreach ($runProfile in ($Data.Profiles ?? @{}).GetEnumerator()) {
        $label = "Profile '$($runProfile.Key)'"
        if ($runProfile.Value.Default -notin @('local', 'cloud')) {
            $problems.Add("$label needs Default 'local' or 'cloud'.")
        }
        foreach ($componentName in @($runProfile.Value.Local) + @($runProfile.Value.Cloud)) {
            if ($componentName -and -not $components.Contains($componentName)) {
                $problems.Add("$label names component '$componentName', which is not defined.")
            }
        }
    }

    if ($problems.Count) {
        throw ("Product '$Name' configuration is invalid:" + [Environment]::NewLine + ($problems -join [Environment]::NewLine))
    }
}
