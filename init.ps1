#Requires -Version 7.4
<#
.SYNOPSIS
Prepares this machine and a product workspace.

.DESCRIPTION
Builds the modules, adds out/ to PSModulePath for this session, imports the entry module and
prepares the product's repositories. Run it again at any time; present repositories are left alone.

.PARAMETER Product
Product to prepare, named by its file in config/products.

.PARAMETER WorkspaceRoot
Directory that holds the product's cloned repositories. Defaults to the product's Workspace setting.

.EXAMPLE
./init.ps1 -Product example
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [String]$Product,

    [String]$WorkspaceRoot
)

$ErrorActionPreference = 'Stop'

$null = & (Join-Path $PSScriptRoot 'build.ps1') -SkipTests
$identity = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'template.psd1')
Import-Module -Name $identity.Name -Force

$prepare = @{ Product = $Product }
if ($WorkspaceRoot) { $prepare.WorkspaceRoot = $WorkspaceRoot }
& "Initialize-$($identity.Prefix)Workspace" @prepare -WhatIf:$WhatIfPreference
