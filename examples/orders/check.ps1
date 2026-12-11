<#
.SYNOPSIS
Example build and test step: fails when service.ps1 does not parse.
#>
$errors = $null
$null = [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'service.ps1'), [ref]$null, [ref]$errors)
if ($errors) {
    $errors | ForEach-Object { Write-Error $_.Message }
    exit 1
}
Write-Host 'service.ps1 parses.'
