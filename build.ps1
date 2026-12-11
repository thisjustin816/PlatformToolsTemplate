#Requires -Version 7.4
<#
.SYNOPSIS
Builds, analyzes and tests every module in this repository.

.DESCRIPTION
Installs missing build dependencies in the current-user scope, builds each module under modules/ into
out/ in dependency order, runs the analyzer, then runs each module's tests and the end-to-end tests.
Returns the built module manifests.

.PARAMETER SkipTests
Builds and analyzes without running tests.

.EXAMPLE
./build.ps1
#>
[CmdletBinding()]
param(
    [Switch]$SkipTests
)

$ErrorActionPreference = 'Stop'

$dependencies = @(
    @{ Name = 'JBUtils'; Version = '[1.12.1,2.0)' }
    @{ Name = 'PSModuleUtils'; Version = '[5.1.0,6.0)' }
    @{ Name = 'Pester'; Version = '[5.6.0,7.0)' }
)
foreach ($dependency in $dependencies) {
    if (-not (Get-InstalledPSResource -Name $dependency.Name -Version $dependency.Version -ErrorAction Ignore)) {
        Install-PSResource -Name $dependency.Name -Version $dependency.Version -Scope CurrentUser -TrustRepository
    }
}
Import-Module -Name PSModuleUtils -MinimumVersion 5.1.0 -MaximumVersion 5.999.999 -ErrorAction Stop

$outputDirectory = Join-Path $PSScriptRoot 'out'
$separator = [IO.Path]::PathSeparator
if (($env:PSModulePath -split $separator) -notcontains $outputDirectory) {
    $env:PSModulePath = $outputDirectory + $separator + $env:PSModulePath
}

# Order modules so each builds after the repository modules it requires, because a build imports it.
$modules = @{}
foreach ($directory in Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot 'modules') -Directory) {
    $manifest = Import-PowerShellDataFile -LiteralPath (Join-Path $directory.FullName 'src' "$($directory.Name).psd1")
    $modules[$directory.Name] = @{
        Directory = $directory.FullName
        Requires  = @($manifest.RequiredModules | ForEach-Object { $_ -is [String] ? $_ : $_.ModuleName })
    }
}
$ordered = [Collections.Generic.List[String]]::new()
while ($ordered.Count -lt $modules.Count) {
    $ready = @($modules.Keys | Sort-Object | Where-Object {
            $name = $_
            $name -notin $ordered -and -not ($modules[$name].Requires | Where-Object {
                    $modules.ContainsKey($_) -and $_ -notin $ordered
                })
        })
    if (-not $ready) { throw 'Repository modules require each other in a cycle.' }
    $ordered.AddRange([String[]]$ready)
}

Push-Location -LiteralPath $PSScriptRoot
try {
    $built = foreach ($name in $ordered) {
        $source = Join-Path $modules[$name].Directory 'src'
        Build-PSModule -Name $name -SourceDirectory $source -OutputDirectory $outputDirectory
        $findings = @(Invoke-PSModuleAnalyzer -SourceDirectory $source -TargetVersion 7.0)
        if ($findings) {
            $findings | Format-Table -Property RuleName, ScriptName, Line, Message -AutoSize -Wrap | Out-String | Write-Host
            throw "Analyzer findings in $name."
        }
    }
    if (-not $SkipTests) {
        foreach ($name in $ordered) {
            Test-PSModule `
                -Name $name `
                -SourceDirectory (Join-Path $modules[$name].Directory 'src') `
                -TestPath (Join-Path $modules[$name].Directory 'tests') `
                -ResultsDirectory (Join-Path $outputDirectory 'tests' $name)
        }
        Test-PSModule `
            -Name 'EndToEnd' `
            -SourceDirectory (Join-Path $PSScriptRoot 'modules') `
            -TestPath (Join-Path $PSScriptRoot 'tests') `
            -ResultsDirectory (Join-Path $outputDirectory 'tests' 'EndToEnd')
    }
    $built
}
finally {
    Pop-Location
}
