#Requires -Version 7.4
<#
.SYNOPSIS
Prepares this machine and a product workspace.

.DESCRIPTION
Builds the modules when their source changed, adds out/ to PSModulePath for this session, imports the
entry module and prepares the product's repositories. Then reports whether the machine is ready to run
the product. Run it again at any time; present repositories are left alone.

.PARAMETER Product
Product to prepare, named by its file in config/products.

.PARAMETER WorkspaceRoot
Directory that holds the product's cloned repositories. Defaults to the product's Workspace setting.

.PARAMETER Check
Reports what is ready and what is missing without preparing the workspace. It still builds the
modules, because the check is one of their commands.

.PARAMETER AsJson
Writes one JSON report and nothing else to standard output, for agents and CI. Git never asks for
credentials. The exit code is 0 when ready, 2 when the report lists something to do and 1 for an error.

.EXAMPLE
./init.ps1 -Product example

.EXAMPLE
pwsh -NoProfile -File ./init.ps1 -Product example -Check -AsJson
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [String]$Product,

    [String]$WorkspaceRoot,

    [Switch]$Check,

    [Switch]$AsJson
)

$ErrorActionPreference = 'Stop'

$identity = Import-PowerShellDataFile -LiteralPath (Join-Path $PSScriptRoot 'template.psd1')
$workspace = @{ Product = $Product }
if ($WorkspaceRoot) { $workspace.WorkspaceRoot = $WorkspaceRoot }
$prepare = {
    & (Join-Path $PSScriptRoot 'build.ps1') -SkipTests -IfChanged
    Import-Module -Name $identity.Name -Force
    if (-not $Check) { & "Initialize-$($identity.Prefix)Workspace" @workspace -WhatIf:$WhatIfPreference }
}

if (-not $AsJson) {
    $repositories = . $prepare | Where-Object { $_.PSObject.TypeNames -contains "$($identity.Name).WorkspaceRepository" }
    if ($WhatIfPreference) { return $repositories }
    return & "Get-$($identity.Prefix)SetupStatus" @workspace
}

$terminalPrompt = $env:GIT_TERMINAL_PROMPT
$env:GIT_TERMINAL_PROMPT = '0'
try { $null = . $prepare 3>&1 4>&1 5>&1 6>&1 }
finally { $env:GIT_TERMINAL_PROMPT = $terminalPrompt }
$report = & "Get-$($identity.Prefix)SetupStatus" @workspace
ConvertTo-Json -InputObject $report -Depth 5
if ($report.State -ne 'Ready') { exit 2 }
