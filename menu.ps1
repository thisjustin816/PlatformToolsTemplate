#Requires -Version 7.4
<#
.SYNOPSIS
Opens the menu for the last product used.

.DESCRIPTION
Builds the modules when their source changed, then opens the menu. For one word from any directory, add
this line to your PowerShell profile with the path of this checkout:

    Set-Alias -Name pt -Value '<checkout>/menu.ps1'

.PARAMETER Product
Product to open instead of the last one used.

.EXAMPLE
./menu.ps1
#>
[CmdletBinding()]
param(
    [String]$Product
)

$ErrorActionPreference = 'Stop'

$null = & (Join-Path $PSScriptRoot 'build.ps1') -SkipTests -IfChanged
$identity = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'template.psd1')
Import-Module -Name $identity.Name -Force

$menu = $Product ? @{ Product = $Product } : @{}
& "Show-$($identity.Prefix)Menu" @menu
