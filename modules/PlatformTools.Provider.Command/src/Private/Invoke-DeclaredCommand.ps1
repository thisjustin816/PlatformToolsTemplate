<#
.SYNOPSIS
Runs a command given as an array of executable and arguments.
#>
function Invoke-DeclaredCommand {
    [CmdletBinding()]
    [OutputType([String])]
    param(
        [Parameter(Mandatory)]
        [String]$Purpose,

        [Object[]]$Command,

        [Parameter(Mandatory)]
        [String]$WorkingDirectory
    )

    if (-not $Command) { throw "The component declares no $Purpose command." }
    Invoke-NativeCommand `
        -FilePath ([String]$Command[0]) `
        -ArgumentList @($Command | Select-Object -Skip 1 | ForEach-Object { [String]$_ }) `
        -WorkingDirectory $WorkingDirectory `
        -FailureMessage "The $Purpose command failed."
}
