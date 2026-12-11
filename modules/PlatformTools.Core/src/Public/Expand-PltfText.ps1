<#
.SYNOPSIS
Replaces {name} placeholders in configuration text.

.DESCRIPTION
Expands strings, and the string values of nested hashtables and arrays, so a reference such as
@{ Parameter = '/{environment}/orders/url' } can be expanded whole. An unknown placeholder is an
error, so a misspelled name fails instead of reaching a cloud lookup.

.PARAMETER InputObject
String, hashtable or array to expand.

.PARAMETER Values
Placeholder values by name.

.EXAMPLE
Expand-PltfText -InputObject '/{environment}/orders/url' -Values @{ environment = 'dev' }
#>
function Expand-PltfText {
    [CmdletBinding()]
    [OutputType([String], [Collections.Specialized.OrderedDictionary], [Object[]])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        [Object]$InputObject,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Values
    )

    if ($InputObject -is [String]) {
        return $InputObject -replace '\{([A-Za-z][A-Za-z0-9]*)\}', {
            $key = $_.Groups[1].Value
            if (-not $Values.Contains($key) -or $null -eq $Values[$key]) {
                throw "Placeholder '{$key}' has no value."
            }
            [String]$Values[$key]
        }
    }
    if ($InputObject -is [Collections.IDictionary]) {
        $expanded = [ordered]@{}
        foreach ($entry in $InputObject.GetEnumerator()) {
            $expanded[$entry.Key] = Expand-PltfText -InputObject $entry.Value -Values $Values
        }
        return $expanded
    }
    if ($InputObject -is [Array]) {
        return , @($InputObject | ForEach-Object { Expand-PltfText -InputObject $_ -Values $Values })
    }
    $InputObject
}
