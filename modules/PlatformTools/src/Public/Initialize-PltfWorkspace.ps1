<#
.SYNOPSIS
Clones a product's missing repositories into its workspace.

.DESCRIPTION
Repositories with a Url are cloned under the workspace root when their directory is missing.
Repositories with a Path are checked only. Present directories are left alone, so the command can
run again at any time. The menu opens this product and workspace next time. Use -WhatIf to see what would be cloned.

.PARAMETER Product
Product name.

.PARAMETER WorkspaceRoot
Directory that holds the clones. Defaults to the product's Workspace setting, then ~/src/<product>.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.EXAMPLE
Initialize-PltfWorkspace -Product example -WhatIf
#>
function Initialize-PltfWorkspace {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String]$WorkspaceRoot,

        [String]$ConfigRoot
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    if (-not $WhatIfPreference) {
        $root = Resolve-ComponentDirectory -Product $definition -WorkspaceRoot $WorkspaceRoot
        Save-MenuChoice -Product $definition.Name -Choice @{ WorkspaceRoot = $root }
    }
    foreach ($repository in $definition.Repositories.GetEnumerator() | Sort-Object -Property Key) {
        $directory = Resolve-ComponentDirectory `
            -Product $definition -WorkspaceRoot $WorkspaceRoot -Repository $repository.Key
        $status = if (Test-Path -LiteralPath $directory -PathType Container) { 'Present' }
        elseif ($repository.Value.Path) { 'Missing' }
        elseif ($PSCmdlet.ShouldProcess($directory, "Clone $($repository.Value.Url)")) {
            $parent = Split-Path -Path $directory -Parent
            $null = New-Item -ItemType Directory -Path $parent -Force
            Invoke-NativeCommand -FilePath 'git' -ArgumentList @('clone', '--', $repository.Value.Url, $directory) `
                -FailureMessage "Cloning '$($repository.Key)' failed."
            'Cloned'
        }
        else { 'WouldClone' }

        [PSCustomObject]@{
            PSTypeName = 'PlatformTools.WorkspaceRepository'
            Repository = $repository.Key
            Directory  = $directory
            Status     = $status
        }
    }
}
