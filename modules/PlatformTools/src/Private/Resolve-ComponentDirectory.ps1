<#
.SYNOPSIS
Finds the workspace root, or the directory a service component builds and runs in.

.DESCRIPTION
The workspace root is WorkspaceRoot when given, otherwise the product's Workspace setting, otherwise
~/src/<product>. A repository with a Path resolves against the configuration directory; one with a
Url resolves to its clone under the workspace root. A component's optional Directory is a
subdirectory of its repository.
#>
function Resolve-ComponentDirectory {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PlatformTools.Product')]
        $Product,

        [String]$WorkspaceRoot,

        [String]$Repository,

        [String]$Component
    )

    $root = if ($WorkspaceRoot) { $WorkspaceRoot }
    elseif ($Product.Workspace) { $Product.Workspace }
    else { Join-Path '~' 'src' $Product.Name }
    if ($root -match '^~(?=$|[\\/])') {
        $root = [Environment]::GetFolderPath('UserProfile') + $root.Substring(1)
    }
    $root = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($root)

    if ($Component) {
        $definition = $Product.Components[$Component]
        $Repository = $definition.Repository
    }
    if (-not $Repository) { return $root }

    $settings = $Product.Repositories[$Repository]
    $directory = if ($settings.Path) {
        [IO.Path]::GetFullPath((Join-Path $Product.ConfigRoot $settings.Path))
    }
    else {
        Join-Path $root $Repository
    }
    if ($Component -and $definition.Directory) { $directory = Join-Path $directory $definition.Directory }
    $directory
}
