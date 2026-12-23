<#
.SYNOPSIS
Reports whether this machine is ready to run a product, without changing anything.

.DESCRIPTION
Checks that the product's repositories are present and asks each extension the product uses for the
programs it needs. State is Ready, or NeedsAction when a repository or a required program is missing.
Cloud CLIs are reported but not required, because a local run does not need them.

.PARAMETER Product
Product name.

.PARAMETER WorkspaceRoot
Directory that holds the product's clones.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.PARAMETER AsJson
Returns the report as JSON.

.EXAMPLE
Get-PltfSetupStatus -Product example -AsJson
#>
function Get-PltfSetupStatus {
    [CmdletBinding()]
    [OutputType([PSCustomObject], [String])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String]$WorkspaceRoot,

        [String]$ConfigRoot,

        [Switch]$AsJson
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    $repositories = @(foreach ($name in $definition.Repositories.Keys | Sort-Object) {
            $directory = Resolve-ComponentDirectory `
                -Product $definition -WorkspaceRoot $WorkspaceRoot -Repository $name
            [PSCustomObject]@{
                PSTypeName = 'PlatformTools.WorkspaceRepository'
                Repository = $name
                Directory  = $directory
                Status     = (Test-Path -LiteralPath $directory -PathType Container) ? 'Present' : 'Missing'
            }
        })

    $uses = [Collections.Generic.List[Collections.IDictionary]]::new()
    $components = @($definition.Components.Values)
    foreach ($stack in $components | Where-Object { $_.Kind -eq 'service' } | Group-Object -Property { $_.Stack }) {
        $uses.Add(@{ Kind = 'Provider'; Name = $stack.Name; Definition = $stack.Group; Required = $true })
    }
    $bindings = @($components | Where-Object { $_.Kind -eq 'resource' -and $_.Bindings.local } |
            ForEach-Object { $_.Bindings.local })
    foreach ($local in $bindings | Group-Object -Property { $_.Using }) {
        $uses.Add(@{ Kind = 'Local'; Name = $local.Name; Definition = $local.Group; Required = $true })
    }
    foreach ($cloud in $components.ForEach({ $_.Bindings.cloud.Using }) | Where-Object { $_ } | Sort-Object -Unique) {
        $settings = $definition.Clouds[$cloud] ?? @{}
        $uses.Add(@{ Kind = 'Cloud'; Name = $cloud; Definition = $settings; Required = $false })
    }
    $requirements = @(foreach ($use in $uses) {
            $extension = Find-PltfExtension -Kind $use.Kind -Name $use.Name
            & "$($extension.Name)\Get-RequirementStatus" -Definition $use.Definition |
                Select-Object -Property Name, State, @{ Name = 'Required'; Expression = { $use.Required } }, Message
        })

    $isBlocked = (
        $repositories.Status -contains 'Missing' -or
        ($requirements | Where-Object { $_.Required -and $_.State -ne 'Ready' })
    )
    $report = [PSCustomObject]@{
        PSTypeName   = 'PlatformTools.SetupStatus'
        Product      = $definition.Name
        State        = $isBlocked ? 'NeedsAction' : 'Ready'
        Repositories = $repositories
        Requirements = $requirements
    }
    $AsJson ? (ConvertTo-Json -InputObject $report -Depth 5) : $report
}
