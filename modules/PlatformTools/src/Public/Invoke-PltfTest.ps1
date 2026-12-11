<#
.SYNOPSIS
Tests a product's services with their stack providers.

.PARAMETER Product
Product name.

.PARAMETER Component
Services to test. Defaults to every service.

.PARAMETER WorkspaceRoot
Directory that holds the product's clones.

.PARAMETER ConfigRoot
Configuration directory that holds products/.

.EXAMPLE
Invoke-PltfTest -Product example
#>
function Invoke-PltfTest {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSShouldProcess', '',
        Justification = 'Invoke-ComponentAction confirms each service and inherits WhatIf and Confirm.'
    )]
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [String]$Product,

        [String[]]$Component,

        [String]$WorkspaceRoot,

        [String]$ConfigRoot
    )

    $definition = Get-PltfProduct -Name $Product -ConfigRoot $ConfigRoot
    Invoke-ComponentAction -Action Test -Product $definition -Component $Component -WorkspaceRoot $WorkspaceRoot
}
