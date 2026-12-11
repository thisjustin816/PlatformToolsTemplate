<#
.SYNOPSIS
Lists the containers running for a product.

.PARAMETER Product
Product name.

.EXAMPLE
Get-LocalResourceStatus -Product example
#>
function Get-LocalResourceStatus {
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [String]$Product
    )

    $lines = Invoke-Docker -ArgumentList @(
        'ps', '--all', '--filter', "label=platformtools.product=$Product", '--format', '{{json .}}'
    )
    foreach ($line in $lines | Where-Object { $_ -like '{*' }) {
        $container = $line | ConvertFrom-Json
        $component = ($container.Labels -split ',' |
                Where-Object { $_ -like 'platformtools.component=*' } |
                ForEach-Object { ($_ -split '=', 2)[1] }) | Select-Object -First 1
        [PSCustomObject]@{
            PSTypeName = 'PlatformTools.LocalResource'
            Product    = $Product
            Component  = $component
            Using      = 'docker'
            Name       = $container.Names
            State      = $container.State
            Ports      = $container.Ports
        }
    }
}
