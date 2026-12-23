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

.PARAMETER IfChanged
Skips the build when out/ already holds modules built from the current source.

.PARAMETER ModuleVersion
Version to give every built module. CI passes the release version; the manifests in source keep a
placeholder.

.EXAMPLE
./build.ps1
#>
[CmdletBinding()]
param(
    [Switch]$SkipTests,

    [Switch]$IfChanged,

    [ValidatePattern('^\d+\.\d+\.\d+$')]
    [String]$ModuleVersion
)

$ErrorActionPreference = 'Stop'

$outputDirectory = Join-Path $PSScriptRoot 'out'
$separator = [IO.Path]::PathSeparator
if (($env:PSModulePath -split $separator) -notcontains $outputDirectory) {
    $env:PSModulePath = $outputDirectory + $separator + $env:PSModulePath
}

# Content rather than timestamps, because a git checkout changes the timestamps of unchanged files.
$inputs = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'modules' '*' 'src') -Recurse -File) +
    @(Get-Item -LiteralPath $PSCommandPath)
$fingerprint = ($inputs | Sort-Object -Property FullName | ForEach-Object {
        "$([IO.Path]::GetRelativePath($PSScriptRoot, $_.FullName)) $((Get-FileHash -LiteralPath $_.FullName).Hash)"
    }) -join "`n"
$fingerprintPath = Join-Path $outputDirectory '.fingerprint'
if ($IfChanged -and (Test-Path -LiteralPath $fingerprintPath) -and
    (Get-Content -LiteralPath $fingerprintPath -Raw) -ceq $fingerprint) {
    return
}
Remove-Item -LiteralPath $fingerprintPath -Force -ErrorAction Ignore

$dependencies = @(
    @{ Name = 'JBUtils'; Version = '[1.15.0,2.0)' }
    @{ Name = 'PSModuleUtils'; Version = '[5.1.0,6.0)' }
    @{ Name = 'PwshSpectreConsole'; Version = '[2.6.3,3.0)' }
    @{ Name = 'Pester'; Version = '[5.6.0,7.0)' }
)
foreach ($dependency in $dependencies) {
    if (-not (Get-InstalledPSResource -Name $dependency.Name -Version $dependency.Version -ErrorAction Ignore)) {
        Install-PSResource -Name $dependency.Name -Version $dependency.Version -Scope CurrentUser -TrustRepository
    }
}
Import-Module -Name PSModuleUtils -MinimumVersion 5.1.0 -MaximumVersion 5.999.999 -ErrorAction Stop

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

$version = $ModuleVersion ? @{ Version = $ModuleVersion } : @{}
$stateDirectory = $env:PLATFORMTOOLS_STATE
Push-Location -LiteralPath $PSScriptRoot
try {
    $built = foreach ($name in $ordered) {
        $source = Join-Path $modules[$name].Directory 'src'
        Build-PSModule -Name $name -SourceDirectory $source -OutputDirectory $outputDirectory @version
        $findings = @(Invoke-PSModuleAnalyzer -SourceDirectory $source -TargetVersion 7.0 -NoSummary)
        if ($findings) {
            $findings | Format-Table -Property RuleName, ScriptName, Line, Message -AutoSize -Wrap | Out-String | Write-Host
            throw "Analyzer findings in $name."
        }
    }
    Set-Content -LiteralPath $fingerprintPath -Value $fingerprint -NoNewline -Encoding utf8NoBOM
    if (-not $SkipTests) {
        # Tests start and remember things, so they get their own state instead of the developer's.
        $env:PLATFORMTOOLS_STATE = Join-Path $outputDirectory 'tests' 'state'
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
    $env:PLATFORMTOOLS_STATE = $stateDirectory
    Pop-Location
}
