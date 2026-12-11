<#
.SYNOPSIS
Loads and validates a product configuration.

.DESCRIPTION
Reads products/<Name>.psd1 from the configuration directory. The directory is ConfigRoot when given,
otherwise PLATFORMTOOLS_CONFIG, otherwise the config directory of this repository.

.PARAMETER Name
Product name, matching its configuration file name.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.EXAMPLE
Get-PltfProduct -Name example
#>
function Get-PltfProduct {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
        [String]$Name,

        [String]$ConfigRoot
    )

    $root = Resolve-ConfigRoot -ConfigRoot $ConfigRoot
    $path = Join-Path $root 'products' "$Name.psd1"
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Product '$Name' has no configuration at '$path'."
    }
    $data = Import-PowerShellDataFile -LiteralPath $path
    Assert-ProductConfig -Name $Name -Data $data

    [PSCustomObject]@{
        PSTypeName   = 'PlatformTools.Product'
        Name         = $Name
        ConfigRoot   = $root
        Workspace    = $data.Workspace
        Repositories = $data.Repositories ?? @{}
        Components   = $data.Components
        Profiles     = $data.Profiles ?? @{}
        Clouds       = $data.Clouds ?? @{}
        PassThrough  = @($data.PassThrough | Where-Object { $_ })
    }
}
