<#
.SYNOPSIS
Returns the header box content for a product: its workspace, profile and the state of each component.
#>
function Get-MenuHeader {
    [CmdletBinding()]
    [OutputType([Collections.Hashtable])]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product,

        [Parameter(Mandatory)]
        [String]$ProfileName,

        [Parameter(Mandatory)]
        [String]$WorkspaceRoot,

        [Parameter(Mandatory)]
        [Collections.IDictionary]$Watch
    )

    $styles = @{ running = 'Good'; starting = 'Busy'; failed = 'Bad'; exited = 'Bad' }
    $entries = [Collections.Generic.List[Collections.IDictionary]]::new()
    $entries.Add(@{ Label = 'Workspace'; Text = $WorkspaceRoot })
    $entries.Add(@{ Label = 'Profile'; Text = $ProfileName; Style = 'Title' })
    foreach ($name in $Product.Components.Keys | Sort-Object) {
        $found = $Watch.Status | Where-Object Component -EQ $name | Select-Object -First 1
        $state = $found ? [String]$found.State : ($Watch.Version ? 'stopped' : 'checking')
        $entries.Add(@{ Label = $name; State = $state; Style = $styles[$state] ?? 'Muted'; Text = $found.Ports })
    }
    $problem = $Watch.Problem ? $Watch.Problem : ($Watch.Status.Message | Where-Object { $_ } | Select-Object -First 1)
    if ($problem) { $entries.Add(@{ Label = 'Problem'; Text = $problem; Style = 'Bad' }) }
    @{ Title = "PlatformTools: $($Product.Name)"; Entry = $entries.ToArray() }
}
